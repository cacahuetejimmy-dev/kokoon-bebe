import 'entity.dart';

enum Sex { fille, garcon, nonPrecise }

/// `families/{familyId}/children/{id}`
class Child extends Entity {
  const Child(
    super.meta, {
    required this.firstName,
    required this.birthDate,
    this.sex = Sex.nonPrecise,
    this.bloodGroup,
    this.allergies = const [],
    this.medicalHistory,
  });

  final String firstName;
  final DateTime birthDate;
  final Sex sex;
  final String? bloodGroup;
  final List<String> allergies;

  /// Antécédents (texte libre).
  final String? medicalHistory;

  /// Âge lisible : « 12 jours », « 5 semaines », « 4 mois et 3 jours ».
  String ageLabel(DateTime now) {
    final days = now.difference(birthDate).inDays;
    if (days < 0) return 'à naître';
    if (days < 28) return '$days jour${days > 1 ? 's' : ''}';
    var months = (now.year - birthDate.year) * 12 + now.month - birthDate.month;
    if (now.day < birthDate.day) months--;
    if (months < 3) {
      final weeks = days ~/ 7;
      return '$weeks semaines';
    }
    final anchor = DateTime(birthDate.year, birthDate.month + months, birthDate.day);
    final rest = now.difference(anchor).inDays;
    return rest == 0 ? '$months mois' : '$months mois et $rest j';
  }

  @override
  Map<String, Object?> toFields() => {
        'firstName': firstName,
        'birthDate': writeDate(birthDate),
        'sex': sex.name,
        'bloodGroup': bloodGroup,
        'allergies': allergies,
        'medicalHistory': medicalHistory,
      };

  static Child fromMap(EntityMeta meta, Map<String, Object?> m) => Child(
        meta,
        firstName: m['firstName'] as String? ?? '',
        birthDate: readDate(m['birthDate']) ?? meta.createdAt,
        sex: readEnum(Sex.values, m['sex'], Sex.nonPrecise),
        bloodGroup: m['bloodGroup'] as String?,
        allergies: readStrings(m['allergies']),
        medicalHistory: m['medicalHistory'] as String?,
      );
}
