import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:uuid/uuid.dart';

import '../models/entity.dart';
import '../models/shared.dart';
import 'pending_write.dart';

const _uuid = Uuid();
const _deepEq = DeepCollectionEquality();

/// Durée de conservation dans la corbeille avant suppression définitive.
const trashRetention = Duration(days: 30);

/// Liste d'entités + état de synchronisation de cette liste.
class EntitySnapshot<T> {
  const EntitySnapshot(
    this.items, {
    required this.hasPendingWrites,
    required this.fromCache,
  });
  final List<T> items;

  /// Au moins une entrée n'est pas encore confirmée par le serveur.
  final bool hasPendingWrites;

  /// Les données viennent du cache local (hors connexion ou démarrage).
  final bool fromCache;
}

/// Accès à une collection `families/{familyId}/{collection}`.
///
/// Toutes les écritures :
///  * renseignent l'auteur et l'heure (createdBy/updatedBy, createdAt/updatedAt) ;
///  * écrivent dans le même lot une entrée d'historique avec l'ancienne
///    valeur des champs modifiés (jamais d'écrasement silencieux) ;
///  * passent par un WriteBatch, qui fonctionne hors connexion
///    (contrairement aux transactions).
class EntityRepository<T extends Entity> {
  EntityRepository({
    required this.firestore,
    required this.familyId,
    required this.collection,
    required this.decode,
    required this.currentUid,
    required this.errors,
    this.summarize,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final FirebaseFirestore firestore;
  final String familyId;
  final String collection;
  final EntityDecoder<T> decode;
  final String currentUid;
  final WriteErrorReporter errors;

  /// Libellé court d'une entité pour le fil d'activité.
  final String Function(T)? summarize;
  final DateTime Function() _clock;

  DocumentReference<Map<String, dynamic>> get _family =>
      firestore.collection('families').doc(familyId);
  CollectionReference<Map<String, dynamic>> get ref =>
      _family.collection(collection);
  CollectionReference<Map<String, dynamic>> get _history =>
      _family.collection('history');

  String newId() => _uuid.v4();

  /// Métadonnées d'une nouvelle entité créée par le parent connecté.
  EntityMeta newMeta({String? id}) =>
      EntityMeta.create(id: id ?? newId(), by: currentUid, at: _clock());

  T _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data()!.cast<String, Object?>();
    return decode(EntityMeta.fromMap(d.id, data), data);
  }

  /// Suit la collection en temps réel (y compris les saisies locales pas
  /// encore envoyées). Par défaut, les entrées de la corbeille sont exclues.
  Stream<EntitySnapshot<T>> watch({
    bool includeDeleted = false,
    bool onlyDeleted = false,
    Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>> q)? query,
  }) {
    final q = query == null ? ref : query(ref);
    return q.snapshots(includeMetadataChanges: true).map((snap) {
      final items = <T>[];
      for (final d in snap.docs) {
        try {
          final e = _fromDoc(d);
          if (onlyDeleted && !e.meta.isDeleted) continue;
          if (!includeDeleted && !onlyDeleted && e.meta.isDeleted) continue;
          items.add(e);
        } catch (_) {
          // Un document illisible ne doit pas masquer les autres.
        }
      }
      return EntitySnapshot(
        items,
        hasPendingWrites: snap.metadata.hasPendingWrites,
        fromCache: snap.metadata.isFromCache,
      );
    });
  }

  Stream<List<T>> watchItems({bool includeDeleted = false}) =>
      watch(includeDeleted: includeDeleted).map((s) => s.items);

  Future<T?> get(String id) async {
    final d = await ref.doc(id).get();
    return d.exists ? _fromDoc(d) : null;
  }

  /// Crée l'entité. L'écriture est visible immédiatement, même hors connexion.
  PendingWrite<T> create(T entity) {
    final batch = firestore.batch();
    batch.set(ref.doc(entity.id), entity.toMap());
    _addHistory(
      batch,
      entity.id,
      ChangeAction.create,
      summary: summarize?.call(entity),
    );
    return PendingWrite(
      entity,
      _commit(batch, 'Impossible d’enregistrer la saisie.'),
    );
  }

  /// Modifie les champs donnés de [current]. Seuls les champs qui changent
  /// vraiment sont écrits, et leur ancienne valeur part dans l'historique.
  PendingWrite<T> update(T current, Map<String, Object?> changes) {
    final before = current.toFields();
    final diff = <String, Map<String, Object?>>{};
    final effective = <String, Object?>{};
    changes.forEach((key, value) {
      final normalized = value is DateTime ? Timestamp.fromDate(value) : value;
      if (!_deepEq.equals(before[key], normalized)) {
        diff[key] = {'from': before[key], 'to': normalized};
        effective[key] = normalized;
      }
    });
    if (effective.isEmpty) return PendingWrite(current, Future.value());

    final now = _clock();
    final merged = {
      ...current.toMap(),
      ...effective,
      'updatedAt': Timestamp.fromDate(now),
      'updatedBy': currentUid,
    };
    final updated = decode(EntityMeta.fromMap(current.id, merged), merged);
    final batch = firestore.batch();
    batch.set(ref.doc(current.id), {
      ...effective,
      'updatedAt': Timestamp.fromDate(now),
      'updatedBy': currentUid,
    }, SetOptions(merge: true));
    _addHistory(
      batch,
      current.id,
      ChangeAction.update,
      changes: diff,
      summary: summarize?.call(updated),
    );
    return PendingWrite(
      updated,
      _commit(batch, 'Impossible d’enregistrer la modification.'),
    );
  }

  /// Met l'entité à la corbeille (restaurable pendant [trashRetention]).
  PendingWrite<void> softDelete(T entity) => _setDeleted(entity, true);

  /// Sort l'entité de la corbeille.
  PendingWrite<void> restore(T entity) => _setDeleted(entity, false);

  PendingWrite<void> _setDeleted(T entity, bool deleted) {
    final now = _clock();
    final batch = firestore.batch();
    batch.set(ref.doc(entity.id), {
      'deletedAt': deleted ? Timestamp.fromDate(now) : null,
      'deletedBy': deleted ? currentUid : null,
      'updatedAt': Timestamp.fromDate(now),
      'updatedBy': currentUid,
    }, SetOptions(merge: true));
    _addHistory(
      batch,
      entity.id,
      deleted ? ChangeAction.delete : ChangeAction.restore,
      summary: summarize?.call(entity),
    );
    return PendingWrite(
      null,
      _commit(
        batch,
        deleted
            ? 'Impossible de mettre à la corbeille.'
            : 'Impossible de restaurer.',
      ),
    );
  }

  /// Supprime définitivement les entrées restées plus de [retention] dans la
  /// corbeille. [onPurge] permet d'effacer les fichiers associés (médias).
  Future<int> purgeExpired({
    Duration retention = trashRetention,
    Future<void> Function(T)? onPurge,
  }) async {
    final limit = _clock().subtract(retention);
    final snap = await ref
        .where('deletedAt', isLessThan: Timestamp.fromDate(limit))
        .get();
    var count = 0;
    for (final d in snap.docs) {
      final e = _fromDoc(d);
      if (e.meta.deletedAt == null || !e.meta.deletedAt!.isBefore(limit)) {
        continue;
      }
      if (onPurge != null) await onPurge(e);
      final batch = firestore.batch();
      batch.delete(ref.doc(e.id));
      _addHistory(batch, e.id, ChangeAction.purge, summary: summarize?.call(e));
      unawaited(_commit(batch, 'Impossible de vider la corbeille.'));
      count++;
    }
    return count;
  }

  void _addHistory(
    WriteBatch batch,
    String docId,
    ChangeAction action, {
    Map<String, Map<String, Object?>> changes = const {},
    String? summary,
  }) {
    final id = newId();
    final record = ChangeRecord(
      id: id,
      collection: collection,
      docId: docId,
      action: action,
      by: currentUid,
      at: _clock(),
      changes: changes,
      summary: summary,
    );
    batch.set(_history.doc(id), record.toMap());
  }

  Future<void> _commit(WriteBatch batch, String message) {
    final future = batch.commit();
    // L'erreur est signalée une seule fois, même si personne n'attend le Future.
    future.catchError((Object e) => errors.report(message, e));
    return future;
  }
}
