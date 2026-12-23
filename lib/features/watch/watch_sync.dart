import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/session.dart';
import '../../core/data/draft_service.dart';
import '../../core/data/entity_repository.dart';
import '../../core/data/family_service.dart';
import '../../core/data/pending_write.dart';
import '../../core/models/entity.dart';
import '../../core/models/family.dart';
import '../../core/models/journal.dart';
import '../../firebase_options.dart';
import '../family_data/family_data.dart';
import '../widgets/home_widget_sync.dart';
import 'watch_logic.dart';

/// Lien avec l'appli de montre (dossier wear/), Android seulement.
///
/// La montre envoie ses saisies au téléphone, qui les garde dans [_inbox] et
/// réveille [watchCallback], même appli fermée. Le résultat repart par
/// [_state] ; [_done] dit à la montre ce qui est enregistré.
const _inbox = 'kk_watch_inbox';
const _done = 'kk_watch_done';
const _state = 'kk_watch_state';
const _child = 'kk_watch_child';
const _pkg = 'fr.kokoonbebe.kokoon_bebe';

/// À appeler au démarrage : dit à Android quelle fonction réveiller, puis
/// récupère les saisies de la montre restées en attente.
Future<void> startWatchLink() async {
  if (!HomeWidgetSync.supported) return;
  try {
    await HomeWidget.registerInteractivityCallback(watchCallback, key: 'watch');
    await HomeWidget.updateWidget(
      qualifiedAndroidName: '$_pkg.WatchCollectReceiver',
    );
  } catch (_) {
    // Téléphone sans services Google : pas de montre possible.
  }
}

Future<void> _publish(Map<String, Object?> state) async {
  await HomeWidget.saveWidgetData<String>(_state, jsonEncode(state));
  await HomeWidget.updateWidget(
    qualifiedAndroidName: '$_pkg.WatchPublishReceiver',
  );
}

Future<void> _queue = Future.value();

/// Réveillée par le téléphone quand la montre envoie ou demande quelque chose.
@pragma('vm:entry-point')
Future<void> watchCallback(Uri? _) {
  // Une seule à la fois : deux saisies rapprochées ne se marchent pas dessus.
  return _queue = _queue.then((_) => _run()).catchError((Object e) {
    debugPrint('kokoon-montre: $e');
  });
}

Future<void> _run() async {
  DartPluginRegistrant.ensureInitialized();
  final options = DefaultFirebaseOptions.currentPlatform;
  if (options == null) return;
  if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
  final firestore = FirebaseFirestore.instance;
  firestore.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  final uid = (await FirebaseAuth.instance.authStateChanges().first)?.uid;
  final errors = WriteErrorReporter();
  final familyId = uid == null
      ? null
      : await FamilyService(
          firestore: firestore,
          uid: uid,
          errors: errors,
        ).currentFamilyId();
  if (uid == null || familyId == null) {
    await _publish({'v': 1, 'problem': 'signedOut'});
    debugPrint('kokoon-montre: personne n’est connecté');
    return;
  }
  final member = await firestore
      .collection('families')
      .doc(familyId)
      .collection('members')
      .doc(uid)
      .get();
  final me = Member.fromMap(uid, member.data()?.cast<String, Object?>() ?? {});
  if (!me.isParent) {
    await _publish({'v': 1, 'problem': 'guest'});
    return;
  }
  final session = AppSession(
    firestore: firestore,
    familyId: familyId,
    me: me,
    drafts: DraftService(await SharedPreferences.getInstance()),
    errors: errors,
  );
  final inbox = await HomeWidget.getWidgetData<String>(_inbox) ?? '[]';
  final done =
      await HomeWidget.getWidgetData<String>(_done, defaultValue: '[]') ?? '[]';
  final r = await handleWatchInbox(
    session,
    inbox: inbox,
    done: done,
    selectedChildId: await HomeWidget.getWidgetData<String>(_child),
  );
  await HomeWidget.saveWidgetData<String>(_done, r.done);
  await _publish(r.state);
  // L'écriture est déjà dans le téléphone ; on laisse une chance au serveur.
  await Future.wait(r.acks)
      .timeout(const Duration(seconds: 15), onTimeout: () => const [])
      .catchError((Object _) => const <void>[]);
}

typedef WatchResult = ({
  Map<String, Object?> state,
  String done,
  List<Future<void>> acks,
});

/// Enregistre les saisies reçues et prépare la réponse pour la montre.
Future<WatchResult> handleWatchInbox(
  AppSession s, {
  required String inbox,
  required String done,
  String? selectedChildId,
  Duration patience = const Duration(seconds: 5),
}) async {
  Future<List<T>> load<T extends Entity>(EntityRepository<T> r) =>
      latest(r.watch(), patience);

  final (kids, treatments, doses, plans, events, appts, pros, journal) = await (
    load(s.children),
    load(s.treatments),
    load(s.doses),
    load(s.carePlans),
    load(s.events),
    load(s.appointments),
    load(s.practitioners),
    load(s.journal),
  ).wait;
  try {
    FamilyWords.learn([s.me, ...await s.family.watchMembers(s.familyId).first]);
  } catch (_) {
    FamilyWords.learn([s.me]);
  }

  final doneIds = [...(jsonDecode(done) as List).whereType<String>()];
  final entries = [
    for (final m in (jsonDecode(inbox) as List).whereType<Map>())
      if (!doneIds.contains(m['id'])) m.cast<String, Object?>(),
  ];
  final acks = <Future<void>>[];
  final after = applyWatchEntries(
    s.journal,
    journal,
    entries,
    onWrite: acks.add,
  );
  doneIds.addAll(entries.map((m) => m['id']).whereType<String>());
  if (doneIds.length > 300) doneIds.removeRange(0, doneIds.length - 300);

  final now = s.clock();
  return (
    state: watchState(
      FamilyData(
        children: kids,
        treatments: treatments,
        doses: doses,
        carePlans: plans,
        events: events,
        appointments: appts,
        practitioners: pros,
        now: now,
      ),
      after,
      now,
      selectedChildId: selectedChildId,
    ),
    done: jsonEncode(doneIds),
    acks: acks,
  );
}

/// La liste confirmée par le serveur (saisies de l'autre parent comprises),
/// ou à défaut, passé [patience], celle gardée dans le téléphone.
Future<List<T>> latest<T>(Stream<EntitySnapshot<T>> stream, Duration patience) {
  final result = Completer<List<T>>();
  List<T>? cached;
  late final StreamSubscription<EntitySnapshot<T>> sub;
  Timer? timer;
  void finish(List<T> items) {
    if (result.isCompleted) return;
    timer?.cancel();
    result.complete(items);
    sub.cancel();
  }

  sub = stream.listen(
    (snap) {
      cached = snap.items;
      if (!snap.fromCache) finish(snap.items);
    },
    onError: (Object e) {
      if (result.isCompleted) return;
      timer?.cancel();
      result.completeError(e);
    },
  );
  timer = Timer(patience, () => finish(cached ?? const []));
  return result.future;
}

/// Tient la montre à jour tant que l'appli du téléphone est ouverte.
class WatchSync extends StatelessWidget {
  const WatchSync({super.key, required this.demo});
  final bool demo;

  static String? _last;

  static void _push(Map<String, Object?> state, String? childId) {
    final key = jsonEncode(state);
    if (key == _last) return;
    _last = key;
    () async {
      try {
        await HomeWidget.saveWidgetData<String>(_child, childId);
        await _publish(state);
      } catch (_) {
        // Pas de montre : rien à faire.
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    if (!HomeWidgetSync.supported || demo || !s.me.isParent) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<String?>(
      valueListenable: s.selectedChildId,
      builder: (context, childId, _) => FamilyDataBuilder(
        builder: (context, data) => StreamBuilder<List<JournalEntry>>(
          stream: s.journal.watchItems(),
          builder: (context, snap) {
            final journal = snap.data;
            if (journal != null) {
              _push(
                watchState(data, journal, s.clock(), selectedChildId: childId),
                childId,
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
