import '../../core/models/pediatric.dart';

/// Vue d'ensemble calculée à partir des RDV, des praticiens et des questions.
class PediatricOverview {
  PediatricOverview({
    required List<Appointment> appointments,
    required this.practitioners,
    required this.questions,
    required this.now,
  }) : upcoming =
           appointments
               .where(
                 (a) =>
                     a.status == AppointmentStatus.planned &&
                         !a.scheduledAt.isBefore(_startOfDay(now)) ||
                     closedEarly(a, now),
               )
               .toList()
             ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt)),
       past =
           appointments
               .where(
                 (a) =>
                     a.status == AppointmentStatus.done &&
                         !closedEarly(a, now) ||
                     a.scheduledAt.isBefore(_startOfDay(now)),
               )
               .toList()
             ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  final List<Appointment> upcoming;
  final List<Appointment> past;
  final Map<String, Practitioner> practitioners;
  final List<PediatricQuestion> questions;
  final DateTime now;

  /// RDV prévu un autre jour, après aujourd'hui.
  static bool isLaterDay(Appointment a, DateTime now) =>
      !a.scheduledAt.isBefore(DateTime(now.year, now.month, now.day + 1));

  /// RDV validé avant sa date, souvent en essayant le mode Consulter. Il reste
  /// à venir : un RDV n'est jamais « passé » avant son jour.
  static bool closedEarly(Appointment a, DateTime now) =>
      a.status == AppointmentStatus.done && isLaterDay(a, now);

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  Practitioner? practitionerOf(Appointment a) =>
      a.practitionerId == null ? null : practitioners[a.practitionerId];

  bool isPediatric(Appointment a) =>
      a.unplannedPlace == null &&
      (practitionerOf(a)?.kind ?? PractitionerKind.pediatre) ==
          PractitionerKind.pediatre;

  /// Prochain RDV chez le pédiatre : cible par défaut des questions sans RDV précis.
  Appointment? get nextPediatric => upcoming.where(isPediatric).firstOrNull;

  Appointment? get next => upcoming.firstOrNull;

  Appointment? byId(String? id) => id == null
      ? null
      : upcoming.followedBy(past).where((a) => a.id == id).firstOrNull;

  /// RDV visé par une question (son RDV, sinon le prochain pédiatre).
  Appointment? targetOf(PediatricQuestion q) =>
      q.appointmentId != null ? byId(q.appointmentId) : nextPediatric;

  /// Questions encore à poser pour ce RDV, importantes d'abord.
  List<PediatricQuestion> openFor(Appointment a) =>
      questions.where((q) => q.isOpen && targetOf(q)?.id == a.id).toList()
        ..sort(
          (x, y) => x.important == y.important
              ? x.meta.createdAt.compareTo(y.meta.createdAt)
              : (x.important ? -1 : 1),
        );

  String whoOf(Appointment a) {
    final p = practitionerOf(a);
    if (p == null) return a.unplannedPlace ?? 'Pédiatre';
    return p.kind == PractitionerKind.autre
        ? p.name
        : '${p.name} · ${p.kind.label}';
  }

  String reasonOf(Appointment a) => a.reasonDetail?.isNotEmpty == true
      ? a.reasonDetail!
      : switch (a.reason) {
          AppointmentReason.visiteObligatoire => 'Visite obligatoire',
          AppointmentReason.vaccin => 'Vaccin',
          AppointmentReason.symptome => 'Consultation',
          AppointmentReason.suivi => 'Suivi',
          AppointmentReason.autre => 'RDV',
        };

  bool isToday(Appointment a) => _startOfDay(a.scheduledAt) == _startOfDay(now);

  /// Préparation du RDV, de 0 à 100 : questions notées, mémo vaccin vu, veille.
  int readiness(Appointment a, {bool vaccineMemoDone = false}) {
    var score = 30;
    final n = openFor(a).length;
    if (n > 0) score += 40;
    if (n >= 3) score += 10;
    if (!a.withVaccine || vaccineMemoDone) score += 20;
    return score.clamp(0, 100);
  }
}
