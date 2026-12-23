import '../../core/data/entity_repository.dart';
import '../../core/models/entity.dart';
import '../../core/models/family.dart';
import '../../core/models/journal.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../agenda/care_tab.dart';
import '../family_data/family_data.dart';

/// Ce que la montre affiche, pour les deux semaines à venir.
///
/// On envoie des heures (en millisecondes), pas des phrases : la montre écrit
/// elle-même « Ce soir » ou « Demain », et reste juste même si le téléphone
/// n'a rien envoyé depuis la veille.
Map<String, Object?> watchState(
  FamilyData data,
  List<JournalEntry> journal,
  DateTime now, {
  String? selectedChildId,
}) {
  final kids = [...data.children];
  final i = kids.indexWhere((k) => k.id == selectedChildId);
  if (i > 0) kids.insert(0, kids.removeAt(i));
  return {
    'v': 1,
    'kids': [
      for (final k in kids)
        {
          'id': k.id,
          'name': k.firstName,
          ..._journalOf(k.id, journal),
          'picks': _picks(data, k.id, now),
          'rdvs': _rdvs(data, k.id, now),
          'doses': _doses(data, k.id, now),
        },
    ],
  };
}

int _ms(DateTime d) => d.millisecondsSinceEpoch;

bool _isMeal(JournalEntry e) =>
    e is BottleFeed || e is FeedingSession || e is SolidMeal;

Map<String, Object?> _journalOf(String childId, List<JournalEntry> all) {
  final mine = all.where((e) => e.childId == childId).toList()
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  final sleep = _sleeping(mine, childId);
  final feed = _feeding(mine, childId);
  final active = feed?.segments.where((g) => g.end == null).firstOrNull;
  final meal = mine.where(_isMeal).firstOrNull;
  final diaper = mine.whereType<DiaperChange>().firstOrNull;
  final bottle = mine
      .whereType<BottleFeed>()
      .where((b) => b.drunkMl != null)
      .firstOrNull;
  int closed(Breast b) => (feed?.segments ?? const <FeedingSegment>[])
      .where((g) => g.breast == b && g.end != null)
      .fold(0, (n, g) => n + g.end!.difference(g.start).inMilliseconds);
  return {
    'sleepSince': sleep == null ? null : _ms(sleep.startedAt),
    'feed': feed == null
        ? null
        : {
            'since': _ms(feed.startedAt),
            'left': closed(Breast.left),
            'right': closed(Breast.right),
            'side': active?.breast.name,
            'sideSince': active == null ? null : _ms(active.start),
          },
    'lastMeal': meal == null ? null : _ms(meal.startedAt),
    'lastDiaper': diaper == null ? null : _ms(diaper.startedAt),
    'lastMl': bottle?.drunkMl,
  };
}

List<Map<String, Object?>> _picks(
  FamilyData data,
  String childId,
  DateTime now,
) {
  final reminder = data.planOf(childId)?.leaveReminderMinutes ?? 40;
  final out = <Map<String, Object?>>[];
  for (var i = 0; i < 14; i++) {
    final date = DateTime(now.year, now.month, now.day + i);
    final day = data.careDay(childId, date);
    if (!day.away || day.pickMinutes == null) continue;
    DateTime at(int minutes) =>
        DateTime(date.year, date.month, date.day, 0, minutes);
    if (!at(day.pickMinutes!).isAfter(now)) continue;
    out.add({
      'at': _ms(at(day.pickMinutes!)),
      'who': FamilyWords.whoOrNull(day.pickBy),
      'place': day.keeper == Giver.creche
          ? 'à la crèche'
          : 'chez ${day.keeper.label.toLowerCase()}',
      'leave': _ms(at(leaveAt(day, reminder)!)),
    });
  }
  return out;
}

List<Map<String, Object?>> _rdvs(
  FamilyData data,
  String childId,
  DateTime now,
) {
  final next =
      data.appointments
          .where(
            (a) =>
                a.childId == childId &&
                a.status == AppointmentStatus.planned &&
                a.scheduledAt.isAfter(now),
          )
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  return [
    for (final a in next.take(3))
      {'at': _ms(a.scheduledAt), 'who': a.whoLabel(data.practitionerOf(a))},
  ];
}

List<Map<String, Object?>> _doses(
  FamilyData data,
  String childId,
  DateTime now,
) => [
  for (var i = 0; i < 2; i++)
    for (final d in data.dosesOn(
      childId,
      DateTime(now.year, now.month, now.day + i),
    ))
      if (!d.done) {'at': _ms(d.due), 'name': d.treatment.medication},
];

SleepSession? _sleeping(List<JournalEntry> all, String childId) => all
    .whereType<SleepSession>()
    .where((e) => e.childId == childId && e.endedAt == null)
    .firstOrNull;

FeedingSession? _feeding(List<JournalEntry> all, String childId) => all
    .whereType<FeedingSession>()
    .where((e) => e.childId == childId && e.endedAt == null)
    .firstOrNull;

/// Écrit dans le journal ce qui a été noté sur la montre.
///
/// Rejouer deux fois la même saisie ne change rien : l'identifiant du document
/// est celui donné par la montre, et un dodo déjà fini ne se termine pas deux
/// fois. [onWrite] reçoit l'accusé du serveur de chaque écriture.
/// Renvoie le journal à jour.
List<JournalEntry> applyWatchEntries(
  EntityRepository<JournalEntry> repo,
  List<JournalEntry> journal,
  List<Map<String, Object?>> entries, {
  void Function(Future<void> ack)? onWrite,
}) {
  final all = [...journal];
  final sorted = [...entries]
    ..sort((a, b) => (readInt(a['at']) ?? 0).compareTo(readInt(b['at']) ?? 0));

  void create(JournalEntry e) {
    final w = repo.create(e);
    onWrite?.call(w.serverAck);
    all.add(w.value);
  }

  void update(JournalEntry e, Map<String, Object?> changes) {
    final w = repo.update(e, changes);
    onWrite?.call(w.serverAck);
    all[all.indexWhere((x) => x.id == e.id)] = w.value;
  }

  List<Map<String, Object?>> closed(FeedingSession f, DateTime at) => [
    for (final g in f.segments)
      (g.end == null
              ? FeedingSegment(breast: g.breast, start: g.start, end: at)
              : g)
          .toMap(),
  ];

  for (final m in sorted) {
    final id = m['id'], kid = m['kid'], ms = readInt(m['at']);
    if (id is! String || kid is! String || ms == null) continue;
    if (all.any((e) => e.id == id)) continue;
    final at = DateTime.fromMillisecondsSinceEpoch(ms);
    EntityMeta meta() => repo.newMeta(id: id);
    final sleep = _sleeping(all, kid);
    final feed = _feeding(all, kid);
    switch (m['op']) {
      case 'bottle':
        create(
          BottleFeed(
            meta(),
            childId: kid,
            startedAt: at,
            drunkMl: readInt(m['ml']),
          ),
        );
      case 'meal':
        create(
          SolidMeal(
            meta(),
            childId: kid,
            startedAt: at,
            food: 'Repas',
            amount: m['amount'] as String?,
          ),
        );
      case 'diaper':
        create(
          DiaperChange(
            meta(),
            childId: kid,
            startedAt: at,
            pee: m['pee'] == true,
            stool: m['stool'] == true,
          ),
        );
      case 'sleepStart':
        if (sleep == null) {
          create(SleepSession(meta(), childId: kid, startedAt: at));
        }
      case 'sleepEnd':
        if (sleep != null && at.isAfter(sleep.startedAt)) {
          update(sleep, {'endedAt': at});
        }
      case 'breast':
        final side = readEnum(Breast.values, m['side'], Breast.left);
        final segment = FeedingSegment(breast: side, start: at);
        if (feed == null) {
          create(
            FeedingSession(
              meta(),
              childId: kid,
              startedAt: at,
              segments: [segment],
            ),
          );
        } else if (!feed.segments.any(
          (g) => g.end == null && g.breast == side,
        )) {
          update(feed, {
            'segments': [...closed(feed, at), segment.toMap()],
          });
        }
      case 'breastPause':
        if (feed != null) update(feed, {'segments': closed(feed, at)});
      case 'breastEnd':
        if (feed != null && !at.isBefore(feed.startedAt)) {
          update(feed, {'endedAt': at, 'segments': closed(feed, at)});
        }
    }
  }
  return all;
}
