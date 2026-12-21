import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Fichiers (photos, sons, courtes vidéos) rangés dans Firestore, découpés en
/// morceaux de 700 Ko : gratuit en forfait Spark (pas de Cloud Storage),
/// partagé entre les deux parents, et disponible hors connexion une fois vu.
///
/// `families/{fid}/blobs/{id}` : {mime, size, parts, createdBy, createdAt}
/// `families/{fid}/blobs/{id}/parts/{n}` : {data}
class BlobStore {
  BlobStore({
    required this.firestore,
    required this.familyId,
    required this.uid,
  });

  final FirebaseFirestore firestore;
  final String familyId;
  final String uid;

  static const partSize = 700 * 1024;

  /// Taille maximale acceptée (une vidéo de 30 s en qualité réduite).
  static const maxBytes = 25 * 1024 * 1024;

  final _cache = <String, Uint8List>{};

  CollectionReference<Map<String, dynamic>> get _blobs =>
      firestore.collection('families').doc(familyId).collection('blobs');

  String newId() => _blobs.doc().id;

  /// Écrit le fichier. Hors connexion, l'envoi part au retour du réseau.
  Future<void> put(String id, Uint8List bytes, {required String mime}) async {
    if (bytes.length > maxBytes) {
      throw StateError('Fichier trop lourd (${bytes.length ~/ 1048576} Mo).');
    }
    _cache[id] = bytes;
    final doc = _blobs.doc(id);
    final parts = (bytes.length / partSize).ceil().clamp(1, 1 << 20);
    var batch = firestore.batch()
      ..set(doc, {
        'mime': mime,
        'size': bytes.length,
        'parts': parts,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    var inBatch = 0;
    final commits = <Future<void>>[];
    for (var i = 0; i < parts; i++) {
      final end = ((i + 1) * partSize).clamp(0, bytes.length);
      batch.set(doc.collection('parts').doc('$i'), {
        'data': Blob(Uint8List.sublistView(bytes, i * partSize, end)),
      });
      // Une écriture groupée Firestore est limitée à 10 Mo.
      if (++inBatch == 8) {
        commits.add(batch.commit());
        batch = firestore.batch();
        inBatch = 0;
      }
    }
    commits.add(batch.commit());
    // Pas d'attente du serveur : le cache local suffit pour continuer.
    for (final c in commits) {
      c.ignore();
    }
  }

  /// Relit le fichier (depuis le cache local si possible).
  Future<Uint8List?> get(String id) async {
    final hit = _cache[id];
    if (hit != null) return hit;
    final doc = await _blobs.doc(id).get();
    final meta = doc.data();
    if (meta == null) return null;
    final n = (meta['parts'] as num?)?.toInt() ?? 0;
    final out = BytesBuilder(copy: false);
    for (var i = 0; i < n; i++) {
      final p = await doc.reference.collection('parts').doc('$i').get();
      final data = p.data()?['data'];
      if (data is Blob) {
        out.add(data.bytes);
      } else if (data is Uint8List) {
        out.add(data);
      } else {
        return null;
      }
    }
    return _cache[id] = out.takeBytes();
  }

  /// Supprime définitivement le fichier (vidage de la corbeille).
  Future<void> delete(String id) async {
    _cache.remove(id);
    final doc = _blobs.doc(id);
    final parts = await doc.collection('parts').get();
    final batch = firestore.batch();
    for (final p in parts.docs) {
      batch.delete(p.reference);
    }
    batch.delete(doc);
    await batch.commit();
  }
}
