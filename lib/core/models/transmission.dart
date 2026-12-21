import 'entity.dart';

/// Type de transmission envoyée par la nounou, mamie ou la crèche.
enum TransmissionKind { repas, sieste, change, humeur, sante, message }

extension TransmissionKindInfo on TransmissionKind {
  String get label => switch (this) {
    TransmissionKind.repas => 'Repas',
    TransmissionKind.sieste => 'Sieste',
    TransmissionKind.change => 'Change',
    TransmissionKind.humeur => 'Humeur',
    TransmissionKind.sante => 'Santé',
    TransmissionKind.message => 'Message',
  };
  String get emoji => switch (this) {
    TransmissionKind.repas => '🍼',
    TransmissionKind.sieste => '😴',
    TransmissionKind.change => '🧷',
    TransmissionKind.humeur => '🙂',
    TransmissionKind.sante => '🌡️',
    TransmissionKind.message => '💬',
  };
}

/// `transmissions` : ce que la personne qui garde l'enfant transmet aux
/// parents (comportement, repas, sieste, message…).
class Transmission extends Entity {
  const Transmission(
    super.meta, {
    required this.childId,
    required this.kind,
    required this.text,
    required this.byName,
    this.important = false,
    this.photoId,
  });
  final String childId;
  final TransmissionKind kind;
  final String text;
  final String byName;
  final bool important;

  /// Photo jointe (fichier dans `blobs`).
  final String? photoId;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'kind': kind.name,
    'text': text,
    'byName': byName,
    'important': important,
    'photoId': photoId,
  };

  static Transmission fromMap(EntityMeta meta, Map<String, Object?> m) =>
      Transmission(
        meta,
        childId: m['childId'] as String? ?? '',
        kind: readEnum(
          TransmissionKind.values,
          m['kind'],
          TransmissionKind.message,
        ),
        text: m['text'] as String? ?? '',
        byName: m['byName'] as String? ?? '',
        important: m['important'] == true,
        photoId: m['photoId'] as String?,
      );
}
