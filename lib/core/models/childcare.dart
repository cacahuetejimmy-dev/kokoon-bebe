import 'entity.dart';
import 'treatment.dart';

/// Une journée type de garde : qui garde l'enfant, qui le dépose, qui le
/// récupère, et à quelle heure.
class CareDay {
  const CareDay({
    this.keeper = Giver.parents,
    this.dropBy,
    this.dropMinutes,
    this.pickBy,
    this.pickMinutes,
  });

  /// Qui garde pendant la journée (jamais [Giver.selonGarde]).
  final Giver keeper;

  /// Prénom de la personne qui dépose / récupère (texte libre : « Maman »…).
  final String? dropBy;
  final int? dropMinutes;
  final String? pickBy;
  final int? pickMinutes;

  bool get away => keeper != Giver.parents;

  CareDay copyWith({
    Giver? keeper,
    String? dropBy,
    int? dropMinutes,
    String? pickBy,
    int? pickMinutes,
  }) => CareDay(
    keeper: keeper ?? this.keeper,
    dropBy: dropBy ?? this.dropBy,
    dropMinutes: dropMinutes ?? this.dropMinutes,
    pickBy: pickBy ?? this.pickBy,
    pickMinutes: pickMinutes ?? this.pickMinutes,
  );

  Map<String, Object?> toMap() => {
    'keeper': keeper.name,
    'dropBy': dropBy,
    'dropMinutes': dropMinutes,
    'pickBy': pickBy,
    'pickMinutes': pickMinutes,
  };

  static CareDay fromMap(Map<String, Object?> m) => CareDay(
    keeper: readEnum(Giver.values, m['keeper'], Giver.parents),
    dropBy: m['dropBy'] as String?,
    dropMinutes: readInt(m['dropMinutes']),
    pickBy: m['pickBy'] as String?,
    pickMinutes: readInt(m['pickMinutes']),
  );
}

/// `childcare/{childId}` : la semaine type de garde d'un enfant
/// (clé 1 = lundi … 7 = dimanche) et le rappel pour partir du travail.
class CarePlan extends Entity {
  const CarePlan(
    super.meta, {
    required this.days,
    this.leaveReminderMinutes = 40,
  });

  String get childId => id;
  final Map<int, CareDay> days;

  /// Rappel « partir du travail » : minutes avant l'heure de récupération.
  final int leaveReminderMinutes;

  /// Semaine par défaut : crèche du lundi au vendredi, parents le week-end.
  static Map<int, CareDay> get defaultDays => {
    for (var d = 1; d <= 7; d++)
      d: CareDay(
        keeper: d <= 5 ? Giver.creche : Giver.parents,
        dropMinutes: d <= 5 ? 8 * 60 + 30 : null,
        pickMinutes: d <= 5 ? 17 * 60 + 30 : null,
      ),
  };

  CareDay dayOf(DateTime d) => days[d.weekday] ?? defaultDays[d.weekday]!;

  @override
  Map<String, Object?> toFields() => {
    'days': {for (final e in days.entries) '${e.key}': e.value.toMap()},
    'leaveReminderMinutes': leaveReminderMinutes,
  };

  static CarePlan fromMap(EntityMeta meta, Map<String, Object?> m) {
    final raw = m['days'];
    final days = <int, CareDay>{...defaultDays};
    if (raw is Map) {
      raw.forEach((k, v) {
        final d = int.tryParse('$k');
        if (d != null && v is Map) {
          days[d] = CareDay.fromMap(v.cast<String, Object?>());
        }
      });
    }
    return CarePlan(
      meta,
      days: days,
      leaveReminderMinutes: readInt(m['leaveReminderMinutes']) ?? 40,
    );
  }
}
