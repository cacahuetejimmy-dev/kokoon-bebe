import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../core/data/draft_service.dart';
import '../core/data/entity_repository.dart';
import '../core/data/family_service.dart';
import '../core/data/pending_write.dart';
import '../core/models/child.dart';
import '../core/models/entity.dart';
import '../core/models/family.dart';
import '../core/models/childcare.dart';
import '../core/models/family_event.dart';
import '../core/models/pediatric.dart';
import '../core/media/blob_store.dart';
import '../core/ai/kokoon_ai.dart';
import '../features/weather/weather_service.dart';
import 'prefs.dart';
import '../core/models/evidence.dart';
import '../core/models/journal.dart';
import '../core/models/measurement.dart';
import '../core/models/relay.dart';
import '../core/models/transmission.dart';
import '../core/models/treatment.dart';

/// Tout ce dont les écrans ont besoin : la famille, la personne connectée,
/// l'enfant affiché et les dépôts de données.
class AppSession {
  AppSession({
    required this.firestore,
    required this.familyId,
    required this.me,
    required this.drafts,
    required this.errors,
    DateTime Function()? clock,
    this.signOut,
    this.ai,
  }) : clock = clock ?? DateTime.now {
    family = FamilyService(
      firestore: firestore,
      uid: me.uid,
      errors: errors,
      clock: this.clock,
    );
    EntityRepository<T> repo<T extends Entity>(
      String c,
      EntityDecoder<T> d, [
      String Function(T)? sum,
    ]) => EntityRepository<T>(
      firestore: firestore,
      familyId: familyId,
      collection: c,
      decode: d,
      currentUid: me.uid,
      errors: errors,
      summarize: sum,
      clock: this.clock,
    );
    children = repo('children', Child.fromMap, (c) => c.firstName);
    practitioners = repo('practitioners', Practitioner.fromMap, (p) => p.name);
    appointments = repo('appointments', Appointment.fromMap);
    questions = repo('questions', PediatricQuestion.fromMap, (q) => q.text);
    consultations = repo('consultations', ConsultationReport.fromMap);
    treatments = repo('treatments', Treatment.fromMap, (t) => t.medication);
    doses = repo('doses', DoseGiven.fromMap);
    carePlans = repo('childcare', CarePlan.fromMap);
    events = repo('events', FamilyEvent.fromMap, (e) => e.title);
    categories = repo('categories', CustomCategory.fromMap, (c) => c.label);
    transmissions = repo('transmissions', Transmission.fromMap, (t) => t.text);
    measures = repo('measures', Measurement.fromMap);
    journal = repo('journal', JournalEntry.fromMap);
    relays = repo('relays', RelayReceipt.fromMap);
    vaccinations = repo('vaccinations', Vaccination.fromMap, (v) => v.name);
    evidence = repo('evidence', ClinicalEvidence.fromMap, (e) => e.title ?? '');
    blobs = BlobStore(firestore: firestore, familyId: familyId, uid: me.uid);
  }

  final FirebaseFirestore firestore;
  final String familyId;
  final Member me;
  final DraftService drafts;
  final WriteErrorReporter errors;
  final DateTime Function() clock;

  /// Déconnexion (absente en démo).
  final Future<void> Function()? signOut;

  /// IA (Gemini), absente si non activée.
  final KokoonAi? ai;

  late final FamilyService family;
  late final EntityRepository<Child> children;
  late final EntityRepository<Practitioner> practitioners;
  late final EntityRepository<Appointment> appointments;
  late final EntityRepository<PediatricQuestion> questions;
  late final EntityRepository<ConsultationReport> consultations;
  late final EntityRepository<Treatment> treatments;
  late final EntityRepository<DoseGiven> doses;
  late final EntityRepository<CarePlan> carePlans;
  late final EntityRepository<FamilyEvent> events;
  late final EntityRepository<CustomCategory> categories;
  late final EntityRepository<Transmission> transmissions;
  late final EntityRepository<Measurement> measures;
  late final EntityRepository<JournalEntry> journal;
  late final EntityRepository<RelayReceipt> relays;
  late final EntityRepository<Vaccination> vaccinations;
  late final EntityRepository<ClinicalEvidence> evidence;
  late final BlobStore blobs;

  /// Réglages de la personne connectée (couleur, texte, menu, Koko).
  late final AppPrefs prefs = AppPrefs(drafts.prefs, me.uid);

  /// Météo de la ville choisie sur ce téléphone.
  late WeatherService weather = WeatherService(drafts.prefs, clock);

  /// Enfant affiché (sélecteur en haut de l'accueil).
  final selectedChildId = ValueNotifier<String?>(null);
}

class SessionScope extends InheritedWidget {
  const SessionScope({super.key, required this.session, required super.child});
  final AppSession session;

  static AppSession of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.session;

  @override
  bool updateShouldNotify(SessionScope oldWidget) =>
      oldWidget.session != session;
}

// ----- Aides d'affichage en français -----

const _months = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];
const _days = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

String frTime(DateTime d) => '${d.hour}h${d.minute.toString().padLeft(2, '0')}';
String frDay(DateTime d) =>
    '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
String frDayShort(DateTime d) {
  final m = _months[d.month - 1];
  if (m.length <= 4) return '${d.day} $m';
  return '${d.day} ${m.substring(0, d.month == 6 || d.month == 7 ? 4 : 3)}.';
}

String frDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// Jour, avec l'année si ce n'est pas l'année en cours.
String frDayIn(DateTime d, DateTime now) =>
    d.year == now.year ? frDay(d) : '${frDay(d)} ${d.year}';
String frMonth(DateTime d) => '${_months[d.month - 1]} ${d.year}';
String capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String relativeDay(DateTime d, DateTime now) {
  final a = DateTime(now.year, now.month, now.day);
  final b = DateTime(d.year, d.month, d.day);
  final n = b.difference(a).inDays;
  if (n == 0) return 'aujourd’hui';
  if (n == 1) return 'demain';
  if (n > 1 && n < 7) return 'dans $n jours';
  if (n >= 7 && n < 60) {
    return 'dans ${(n / 7).round()} semaine${n >= 11 ? 's' : ''}';
  }
  if (n >= 60) return 'dans ${(n / 30).round()} mois';
  return 'il y a ${-n} jour${n < -1 ? 's' : ''}';
}
