import 'entity.dart';

enum EvidenceType { photo, video, audio, document }

/// Pris dans l'app (jamais dans la galerie du téléphone) ou importé.
enum EvidenceSource { inApp, imported }

/// `evidence` : preuve clinique (photo, vidéo, son, document).
///
/// Le fichier est chiffré avec la clé de la famille avant l'envoi : le
/// serveur ne stocke qu'un contenu illisible ([storagePath] finit par `.enc`).
///
/// Le fichier vit d'abord dans le dossier permanent de l'app
/// ([localPath], relatif à la racine média), puis est envoyé dans
/// Cloud Storage ([storagePath]) pour que l'autre parent le récupère.
class ClinicalEvidence extends Entity {
  const ClinicalEvidence(
    super.meta, {
    required this.childId,
    required this.type,
    required this.capturedAt,
    required this.localPath,
    this.storagePath,
    this.uploaded = false,
    this.durationSeconds,
    this.context,
    this.symptom,
    this.questionId,
    this.appointmentId,
    this.journalEntryId,
    this.source = EvidenceSource.inApp,
    this.galleryAssetId,
    this.removedFromGallery = false,
    this.title,
    this.mime,
    this.byName,
    this.category,
  });

  final String childId;
  final EvidenceType type;
  final DateTime capturedAt;
  final String localPath;
  final String? storagePath;
  final bool uploaded;
  final double? durationSeconds;

  /// « après le repas », « au coucher »…
  final String? context;
  final String? symptom;
  final String? questionId;
  final String? appointmentId;
  final String? journalEntryId;
  final EvidenceSource source;

  /// Identifiant de l'original dans la galerie du téléphone (import).
  final String? galleryAssetId;

  /// L'original a été retiré de la galerie après confirmation du système.
  final bool removedFromGallery;
  final String? title;

  /// Type de fichier (image/jpeg, audio/mp4, audio/webm, video/mp4…).
  final String? mime;

  /// Qui l'a pris (affiché aux autres membres).
  final String? byName;

  /// Pour un document : ordonnance, analyse, courrier, autre.
  final String? category;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'type': type.name,
    'capturedAt': writeDate(capturedAt),
    'localPath': localPath,
    'storagePath': storagePath,
    'uploaded': uploaded,
    'durationSeconds': durationSeconds,
    'context': context,
    'symptom': symptom,
    'questionId': questionId,
    'appointmentId': appointmentId,
    'journalEntryId': journalEntryId,
    'source': source.name,
    'galleryAssetId': galleryAssetId,
    'removedFromGallery': removedFromGallery,
    'title': title,
    'mime': mime,
    'byName': byName,
    'category': category,
  };

  static ClinicalEvidence fromMap(EntityMeta meta, Map<String, Object?> m) =>
      ClinicalEvidence(
        meta,
        childId: m['childId'] as String? ?? '',
        type: readEnum(EvidenceType.values, m['type'], EvidenceType.photo),
        capturedAt: readDate(m['capturedAt']) ?? meta.createdAt,
        localPath: m['localPath'] as String? ?? '',
        storagePath: m['storagePath'] as String?,
        uploaded: m['uploaded'] == true,
        durationSeconds: readDouble(m['durationSeconds']),
        context: m['context'] as String?,
        symptom: m['symptom'] as String?,
        questionId: m['questionId'] as String?,
        appointmentId: m['appointmentId'] as String?,
        journalEntryId: m['journalEntryId'] as String?,
        source: readEnum(
          EvidenceSource.values,
          m['source'],
          EvidenceSource.inApp,
        ),
        galleryAssetId: m['galleryAssetId'] as String?,
        removedFromGallery: m['removedFromGallery'] == true,
        title: m['title'] as String?,
        mime: m['mime'] as String?,
        byName: m['byName'] as String?,
        category: m['category'] as String?,
      );
}
