import 'entity.dart';

/// `relays/{childId}_{jour}` : « Bien reçu », une fois pour les deux parents.
class RelayReceipt extends Entity {
  const RelayReceipt(
    super.meta, {
    required this.childId,
    required this.byName,
    required this.at,
  });
  final String childId;
  final String byName;
  final DateTime at;

  static String idFor(String childId, DateTime day) =>
      '${childId}_${day.year}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}';

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'byName': byName,
    'at': writeDate(at),
  };

  static RelayReceipt fromMap(EntityMeta meta, Map<String, Object?> m) =>
      RelayReceipt(
        meta,
        childId: m['childId'] as String? ?? '',
        byName: m['byName'] as String? ?? '',
        at: readDate(m['at']) ?? meta.createdAt,
      );
}
