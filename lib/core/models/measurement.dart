import 'entity.dart';

/// `families/{familyId}/measures/{id}` : une mesure prise hors consultation
/// (maison, PMI, pharmacie). Celles du pédiatre viennent du compte-rendu.
class Measurement extends Entity {
  const Measurement(
    super.meta, {
    required this.childId,
    required this.takenAt,
    this.weightKg,
    this.heightCm,
    this.headCm,
    this.note,
  });

  final String childId;
  final DateTime takenAt;
  final double? weightKg;
  final double? heightCm;
  final double? headCm;
  final String? note;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'takenAt': writeDate(takenAt),
    'weightKg': weightKg,
    'heightCm': heightCm,
    'headCm': headCm,
    'note': note,
  };

  static Measurement fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Measurement(
        meta,
        childId: m['childId'] as String? ?? '',
        takenAt: readDate(m['takenAt']) ?? meta.createdAt,
        weightKg: (m['weightKg'] as num?)?.toDouble(),
        heightCm: (m['heightCm'] as num?)?.toDouble(),
        headCm: (m['headCm'] as num?)?.toDouble(),
        note: m['note'] as String?,
      );
}
