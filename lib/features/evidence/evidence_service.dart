import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../core/media/blob_store.dart';
import '../../core/media/playable.dart';
import '../../core/models/evidence.dart';

/// Ajoute une preuve : le fichier part dans Firestore (partagé avec l'autre
/// parent) ou, s'il est trop lourd, reste sur ce téléphone.
Future<ClinicalEvidence?> saveEvidence(
  AppSession s, {
  required String childId,
  required EvidenceType type,
  required Uint8List bytes,
  required String ext,
  required String mime,
  EvidenceSource source = EvidenceSource.inApp,
  String? title,
  String? context,
  String? appointmentId,
  double? durationSeconds,
  String? category,
}) async {
  final meta = s.evidence.newMeta();
  final name = '${meta.id}.$ext';
  String? storagePath;
  var localPath = '';
  if (bytes.length <= BlobStore.maxBytes) {
    await s.blobs.put(meta.id, bytes, mime: mime);
    storagePath = 'blobs/${meta.id}';
  } else {
    final kept = await keepLocal(bytes, name);
    if (kept == null) return null;
    localPath = kept;
  }
  final e = ClinicalEvidence(
    meta,
    childId: childId,
    type: type,
    capturedAt: s.clock(),
    localPath: localPath,
    storagePath: storagePath,
    uploaded: storagePath != null,
    durationSeconds: durationSeconds,
    context: context,
    appointmentId: appointmentId,
    source: source,
    title: title,
    mime: mime,
    byName: s.me.label,
    category: category,
  );
  s.evidence.create(e);
  return e;
}

/// Octets d'une preuve, d'où qu'elle vienne.
Future<Uint8List?> evidenceBytes(AppSession s, ClinicalEvidence e) async {
  if (e.storagePath != null) return s.blobs.get(e.id);
  if (e.localPath.isNotEmpty) return readLocal(e.localPath);
  return null;
}

String evidenceExt(ClinicalEvidence e) => switch (e.type) {
  EvidenceType.photo || EvidenceType.document => 'jpg',
  EvidenceType.video => 'mp4',
  EvidenceType.audio => (e.mime ?? '').contains('webm') ? 'webm' : 'm4a',
};

/// Prend une photo ou une vidéo avec l'appareil (jamais rangée dans la
/// galerie), ou en importe une.
Future<(Uint8List, String, String)?> pickMedia(
  BuildContext context, {
  required bool video,
  required bool camera,
}) async {
  final picker = ImagePicker();
  final source = camera ? ImageSource.camera : ImageSource.gallery;
  final XFile? f = video
      ? await picker.pickVideo(
          source: source,
          maxDuration: const Duration(seconds: 30),
        )
      : await picker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 75,
        );
  if (f == null) return null;
  final bytes = await f.readAsBytes();
  final ext = video ? 'mp4' : 'jpg';
  final mime = video ? (f.mimeType ?? 'video/mp4') : 'image/jpeg';
  return (bytes, ext, mime);
}
