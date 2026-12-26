import '../../app/session.dart';
import '../../core/growth/growth.dart';
import '../../core/models/child.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../agenda/agenda_logic.dart';
import '../journal/journal_digest.dart';

/// Ce que contient la fiche d'une page pour le médecin : seulement ce que la
/// famille a noté, sans interprétation.
class FicheData {
  const FicheData({
    required this.child,
    required this.now,
    required this.treatments,
    required this.questions,
    required this.weights,
    required this.lengths,
    required this.heads,
    required this.week,
    this.next,
    this.nextWho,
    this.nextReason,
    this.lastConclusion,
  });
  final Child child;
  final DateTime now;
  final List<Treatment> treatments;

  /// Questions à poser, importantes d'abord.
  final List<PediatricQuestion> questions;
  final List<GrowthPoint> weights, lengths, heads;

  /// (titre, faits) des 7 derniers jours.
  final List<(String, List<String>)> week;
  final Appointment? next;
  final String? nextWho, nextReason;

  /// Date et conclusion du dernier compte-rendu validé.
  final (DateTime, String)? lastConclusion;
}

/// [appointmentId] : la fiche d'un RDV précis ; sinon celle du prochain.
Future<FicheData> loadFiche(
  AppSession s,
  Child child, {
  String? appointmentId,
}) async {
  final now = s.clock();
  final appts = [
    for (final a in await s.appointments.watchItems().first)
      if (a.childId == child.id) a,
  ];
  final o = PediatricOverview(
    appointments: appts,
    practitioners: {
      for (final p in await s.practitioners.watchItems().first) p.id: p,
    },
    questions: [
      for (final q in await s.questions.watchItems().first)
        if (q.childId == child.id) q,
    ],
    now: now,
  );
  final next = o.byId(appointmentId) ?? o.nextPediatric ?? o.next;
  final reports = await s.consultations.watchItems().first;
  final measures = await s.measures.watchItems().first;
  final dates = {for (final a in appts) a.id: a.scheduledAt};
  List<GrowthPoint> points(GrowthMeasure g) => growthPoints(
    g,
    childId: child.id,
    reports: reports,
    measures: measures,
    appointmentDates: dates,
  );
  final digest = digestJournal(
    entries: await s.journal.watchItems().first,
    measures: const [],
    childId: child.id,
    from: now.subtract(const Duration(days: 7)),
    to: now,
  );
  final done = [
    for (final r in reports)
      if (r.childId == child.id &&
          r.validated &&
          (r.conclusion?.trim().isNotEmpty ?? false))
        (r.startedAt ?? dates[r.id] ?? r.meta.createdAt, r.conclusion!),
  ]..sort((a, b) => b.$1.compareTo(a.$1));
  return FicheData(
    child: child,
    now: now,
    next: next,
    nextWho: next == null ? null : o.whoOf(next),
    nextReason: next == null ? null : o.reasonOf(next),
    questions: next == null
        ? [
            for (final q in o.questions)
              if (q.isOpen) q,
          ]
        : o.openFor(next),
    treatments: [
      for (final t in await s.treatments.watchItems().first)
        if (t.childId == child.id && t.isActiveOn(now)) t,
    ],
    weights: points(GrowthMeasure.weight),
    lengths: points(GrowthMeasure.length),
    heads: points(GrowthMeasure.head),
    week: [
      for (final (t, l) in digest.sections)
        if (l.isNotEmpty) (t, l.take(2).toList()),
    ],
    lastConclusion: done.firstOrNull,
  );
}
