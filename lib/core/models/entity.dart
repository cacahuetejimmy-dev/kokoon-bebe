import 'package:cloud_firestore/cloud_firestore.dart';

/// Métadonnées communes à toutes les données de la famille.
///
/// Chaque document Firestore porte ces champs, ce qui permet d'afficher
/// « Saisi par Papa à 02h15 », de garder une corbeille (suppression douce)
/// et de tracer chaque modification.
class EntityMeta {
  const EntityMeta({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.createdBy,
    required this.updatedBy,
    this.deletedAt,
    this.deletedBy,
  });

  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// uid Firebase du parent qui a créé l'entrée.
  final String createdBy;

  /// uid Firebase du parent qui a modifié l'entrée en dernier.
  final String updatedBy;

  /// Renseigné quand l'entrée est dans la corbeille (restaurable 30 jours).
  final DateTime? deletedAt;
  final String? deletedBy;

  bool get isDeleted => deletedAt != null;

  factory EntityMeta.create({
    required String id,
    required String by,
    DateTime? at,
  }) {
    final now = at ?? DateTime.now();
    return EntityMeta(
      id: id,
      createdAt: now,
      updatedAt: now,
      createdBy: by,
      updatedBy: by,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
    'createdBy': createdBy,
    'updatedBy': updatedBy,
    'deletedAt': deletedAt == null ? null : Timestamp.fromDate(deletedAt!),
    'deletedBy': deletedBy,
  };

  factory EntityMeta.fromMap(String id, Map<String, Object?> m) => EntityMeta(
    id: id,
    createdAt:
        readDate(m['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    updatedAt:
        readDate(m['updatedAt']) ??
        readDate(m['createdAt']) ??
        DateTime.fromMillisecondsSinceEpoch(0),
    createdBy: m['createdBy'] as String? ?? '',
    updatedBy: m['updatedBy'] as String? ?? m['createdBy'] as String? ?? '',
    deletedAt: readDate(m['deletedAt']),
    deletedBy: m['deletedBy'] as String?,
  );
}

/// Toute donnée rangée sous `families/{familyId}/{collection}`.
abstract class Entity {
  const Entity(this.meta);
  final EntityMeta meta;

  String get id => meta.id;

  /// Champs propres au modèle, sans les métadonnées.
  Map<String, Object?> toFields();

  Map<String, Object?> toMap() => {...meta.toMap(), ...toFields()};
}

typedef EntityDecoder<T extends Entity> = T Function(
  EntityMeta meta,
  Map<String, Object?> data,
);

// ----- Aides de (dé)sérialisation, tolérantes aux champs manquants -----

DateTime? readDate(Object? v) {
  if (v == null) return null;
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
  if (v is String) return DateTime.tryParse(v);
  return null;
}

Timestamp? writeDate(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

T readEnum<T extends Enum>(List<T> values, Object? v, T fallback) {
  for (final e in values) {
    if (e.name == v) return e;
  }
  return fallback;
}

double? readDouble(Object? v) => v is num ? v.toDouble() : null;
int? readInt(Object? v) => v is num ? v.toInt() : null;

List<String> readStrings(Object? v) =>
    v is List ? v.whereType<String>().toList(growable: false) : const [];
