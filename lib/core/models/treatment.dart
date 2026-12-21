import 'entity.dart';

/// Moments de prise, dans l'ordre de la journée.
enum DoseSlot { matin, midi, gouter, soir, coucher }

extension DoseSlotInfo on DoseSlot {
  String get label => switch (this) {
    DoseSlot.matin => 'Matin',
    DoseSlot.midi => 'Midi',
    DoseSlot.gouter => 'Goûter',
    DoseSlot.soir => 'Soir',
    DoseSlot.coucher => 'Coucher',
  };

  /// Heure proposée par défaut, en minutes depuis minuit.
  int get defaultMinutes => switch (this) {
    DoseSlot.matin => 8 * 60,
    DoseSlot.midi => 12 * 60,
    DoseSlot.gouter => 16 * 60,
    DoseSlot.soir => 19 * 60,
    DoseSlot.coucher => 21 * 60,
  };

  /// Pendant la journée de garde (crèche, nounou…) plutôt qu'à la maison.
  bool get daytime => this == DoseSlot.midi || this == DoseSlot.gouter;
}

/// Qui donne une prise. [selonGarde] suit le planning de garde du jour.
enum Giver { selonGarde, parents, creche, nounou, mamie }

extension GiverLabel on Giver {
  String get label => switch (this) {
    Giver.selonGarde => 'Selon la garde',
    Giver.parents => 'Parents',
    Giver.creche => 'Crèche',
    Giver.nounou => 'Nounou',
    Giver.mamie => 'Mamie',
  };
}

/// Une prise prévue chaque jour : moment, heure, qui donne.
class DosePlan {
  const DosePlan({
    required this.slot,
    required this.minutes,
    this.giver = Giver.selonGarde,
  });
  final DoseSlot slot;
  final int minutes;
  final Giver giver;

  String get time =>
      '${minutes ~/ 60}h${(minutes % 60).toString().padLeft(2, '0')}';

  Map<String, Object?> toMap() => {
    'slot': slot.name,
    'minutes': minutes,
    'giver': giver.name,
  };

  static DosePlan fromMap(Map<String, Object?> m) {
    final slot = readEnum(DoseSlot.values, m['slot'], DoseSlot.matin);
    return DosePlan(
      slot: slot,
      minutes: readInt(m['minutes']) ?? slot.defaultMinutes,
      giver: readEnum(Giver.values, m['giver'], Giver.selonGarde),
    );
  }
}

/// `treatments` : traitement en cours (souvent issu d'une ordonnance).
class Treatment extends Entity {
  const Treatment(
    super.meta, {
    required this.childId,
    required this.medication,
    required this.dose,
    required this.plans,
    required this.startDate,
    this.endDate,
    this.notes,
    this.appointmentId,
  });

  final String childId;
  final String medication;

  /// Ex. « 2,5 ml », « 1 sachet », « 4 gouttes ».
  final String dose;
  final List<DosePlan> plans;

  /// Premier jour (la date seule compte).
  final DateTime startDate;

  /// Dernier jour inclus ; null = en continu.
  final DateTime? endDate;
  final String? notes;
  final String? appointmentId;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  bool isActiveOn(DateTime day) {
    final d = _day(day);
    return !d.isBefore(_day(startDate)) &&
        (endDate == null || !d.isAfter(_day(endDate!)));
  }

  /// Jours restants, aujourd'hui compris (null = en continu).
  int? daysLeft(DateTime now) =>
      endDate == null ? null : _day(endDate!).difference(_day(now)).inDays + 1;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'medication': medication,
    'dose': dose,
    'plans': [for (final p in plans) p.toMap()],
    'startDate': writeDate(startDate),
    'endDate': writeDate(endDate),
    'notes': notes,
    'appointmentId': appointmentId,
  };

  static Treatment fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Treatment(
        meta,
        childId: m['childId'] as String? ?? '',
        medication: m['medication'] as String? ?? '',
        dose: m['dose'] as String? ?? '',
        plans: [
          for (final p in (m['plans'] as List? ?? const []))
            if (p is Map) DosePlan.fromMap(p.cast<String, Object?>()),
        ]..sort((a, b) => a.minutes.compareTo(b.minutes)),
        startDate: readDate(m['startDate']) ?? meta.createdAt,
        endDate: readDate(m['endDate']),
        notes: m['notes'] as String?,
        appointmentId: m['appointmentId'] as String?,
      );
}

/// `doses/{treatmentId}_{aaaammjj}_{moment}` : prise donnée. L'identifiant
/// fixe empêche d'enregistrer deux fois la même prise (anti double dose).
class DoseGiven extends Entity {
  const DoseGiven(
    super.meta, {
    required this.childId,
    required this.treatmentId,
    required this.slot,
    required this.givenAt,
    required this.givenByName,
  });

  final String childId;
  final String treatmentId;
  final DoseSlot slot;
  final DateTime givenAt;
  final String givenByName;

  static String idFor(String treatmentId, DateTime day, DoseSlot slot) =>
      '${treatmentId}_${day.year}${day.month.toString().padLeft(2, '0')}${day.day.toString().padLeft(2, '0')}_${slot.name}';

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'treatmentId': treatmentId,
    'slot': slot.name,
    'givenAt': writeDate(givenAt),
    'givenByName': givenByName,
  };

  static DoseGiven fromMap(EntityMeta meta, Map<String, Object?> m) =>
      DoseGiven(
        meta,
        childId: m['childId'] as String? ?? '',
        treatmentId: m['treatmentId'] as String? ?? '',
        slot: readEnum(DoseSlot.values, m['slot'], DoseSlot.matin),
        givenAt: readDate(m['givenAt']) ?? meta.createdAt,
        givenByName: m['givenByName'] as String? ?? '',
      );
}
