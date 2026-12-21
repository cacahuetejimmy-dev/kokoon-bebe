import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'family_cipher.dart';

/// Envoi d'un fichier déjà chiffré vers le stockage en ligne.
abstract class BlobUploader {
  Future<void> upload(List<int> bytes, String storagePath);
}

/// Retrait d'un original de la galerie du téléphone. Le système demande
/// toujours une confirmation et garde l'original 30 jours dans
/// « Supprimés récemment ». Renvoie les identifiants vraiment retirés.
abstract class GalleryCleaner {
  Future<List<String>> remove(List<String> assetIds);
}

/// Un fichier en attente d'envoi.
class UploadJob {
  UploadJob({
    required this.mediaId,
    required this.localPath,
    required this.storagePath,
    this.attempts = 0,
  });
  final String mediaId;
  final String localPath;
  final String storagePath;
  int attempts;

  Map<String, Object?> toJson() => {
    'mediaId': mediaId,
    'localPath': localPath,
    'storagePath': storagePath,
    'attempts': attempts,
  };
  factory UploadJob.fromJson(Map<String, dynamic> m) => UploadJob(
    mediaId: m['mediaId'] as String,
    localPath: m['localPath'] as String,
    storagePath: m['storagePath'] as String,
    attempts: (m['attempts'] as num?)?.toInt() ?? 0,
  );
}

/// Résultat d'un ajout : chemin local (relatif à [MediaStore.root]) et futur chemin en ligne.
class StoredMedia {
  const StoredMedia(this.mediaId, this.localPath, this.storagePath);
  final String mediaId;
  final String localPath;
  final String storagePath;
}

/// Photos, vidéos, sons et documents de la famille.
///
///  * Le fichier est d'abord copié dans le dossier privé de l'app : il est
///    consultable tout de suite, même hors connexion, et n'apparaît jamais
///    dans la galerie du téléphone.
///  * Il est ensuite chiffré avec la clé de la famille puis envoyé ; la file
///    d'attente survit à la fermeture de l'app et reprend au retour du réseau.
class MediaStore {
  MediaStore({
    required this.root,
    required this.familyId,
    required this.cipher,
    required this.uploader,
  });

  /// Dossier privé de l'app (getApplicationSupportDirectory()/media).
  final Directory root;
  final String familyId;
  final FamilyCipher cipher;
  final BlobUploader uploader;

  File get _queueFile => File(p.join(root.path, 'upload_queue.json'));

  Future<List<UploadJob>> pending() async {
    if (!await _queueFile.exists()) return [];
    final raw = jsonDecode(await _queueFile.readAsString()) as List;
    return raw
        .map((e) => UploadJob.fromJson((e as Map).cast<String, dynamic>()))
        .toList();
  }

  Future<void> _save(List<UploadJob> jobs) async {
    await root.create(recursive: true);
    final tmp = File('${_queueFile.path}.tmp');
    await tmp.writeAsString(jsonEncode(jobs.map((j) => j.toJson()).toList()));
    await tmp.rename(_queueFile.path); // écriture atomique
  }

  /// Copie [source] dans le dossier privé et l'ajoute à la file d'envoi.
  Future<StoredMedia> add(File source) async {
    final id = const Uuid().v4();
    final ext = p.extension(source.path).toLowerCase();
    final rel = p.join('files', '$id$ext');
    final dest = File(p.join(root.path, rel));
    await dest.parent.create(recursive: true);
    await source.copy(dest.path);
    final storagePath = 'families/$familyId/media/$id.enc';
    final jobs = await pending()
      ..add(UploadJob(mediaId: id, localPath: rel, storagePath: storagePath));
    await _save(jobs);
    return StoredMedia(id, rel, storagePath);
  }

  File fileFor(String localPath) => File(p.join(root.path, localPath));

  /// Envoie ce qui attend. À appeler au démarrage et au retour du réseau.
  /// [onUploaded] permet de marquer la preuve comme envoyée dans Firestore.
  /// Renvoie le nombre de fichiers envoyés ; les échecs restent dans la file.
  Future<int> processQueue({
    Future<void> Function(UploadJob job)? onUploaded,
  }) async {
    final jobs = await pending();
    final left = <UploadJob>[];
    var sent = 0;
    for (final job in jobs) {
      final f = fileFor(job.localPath);
      if (!await f.exists()) continue; // supprimé entre-temps : rien à envoyer
      try {
        final enc = await cipher.encrypt(await f.readAsBytes());
        await uploader.upload(enc, job.storagePath);
        if (onUploaded != null) await onUploaded(job);
        sent++;
      } catch (_) {
        job.attempts++;
        left.add(job);
      }
    }
    await _save(left);
    return sent;
  }

  /// Libère de la place sur le téléphone : supprime la copie locale d'un
  /// fichier déjà envoyé. Il reste lisible en ligne et se retélécharge à la demande.
  Future<void> evictLocal(String localPath) async {
    final f = fileFor(localPath);
    if (await f.exists()) await f.delete();
  }
}
