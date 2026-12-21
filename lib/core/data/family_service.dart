import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/family.dart';
import 'pending_write.dart';

/// Raison pour laquelle un code d'invitation est refusé.
enum JoinError { unknownCode, expired, alreadyUsed, alreadyMember }

class JoinException implements Exception {
  const JoinException(this.reason);
  final JoinError reason;

  String get message => switch (reason) {
    JoinError.unknownCode => 'Ce code n’existe pas. Vérifiez les lettres.',
    JoinError.expired => 'Ce code a expiré. Demandez-en un nouveau.',
    JoinError.alreadyUsed => 'Ce code a déjà servi. Demandez-en un nouveau.',
    JoinError.alreadyMember => 'Vous faites déjà partie d’une famille.',
  };

  @override
  String toString() => message;
}

/// Foyer, membres et invitations.
///
/// Structure Firestore :
///  * `users/{uid}` → `{familyId, kind}` : retrouve la famille au démarrage ;
///  * `families/{familyId}` et `families/{familyId}/members/{uid}` ;
///  * `invites/{code}` : codes à usage unique, valables [inviteValidity].
///
/// Les parents ont un accès complet. Un invité (nounou, mamie, crèche) n'a
/// accès qu'à ce que décrit son [GuestScope] : les règles de sécurité
/// (firestore.rules) appliquent la même logique côté serveur.
class FamilyService {
  FamilyService({
    required this.firestore,
    required this.uid,
    required this.errors,
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  final FirebaseFirestore firestore;
  final String uid;
  final WriteErrorReporter errors;
  final DateTime Function() _clock;
  final Random _random;

  static const inviteValidity = Duration(days: 7);

  /// Lettres sans ambiguïté à l'oral ou à l'écrit (pas de O/0, I/1, L).
  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  CollectionReference<Map<String, dynamic>> get _families =>
      firestore.collection('families');
  CollectionReference<Map<String, dynamic>> get _invites =>
      firestore.collection('invites');
  DocumentReference<Map<String, dynamic>> get _user =>
      firestore.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> _members(String familyId) =>
      _families.doc(familyId).collection('members');

  /// Famille du membre connecté, ou null s'il n'en a pas encore.
  Future<String?> currentFamilyId() async {
    final d = await _user.get();
    return d.data()?['familyId'] as String?;
  }

  /// Crée le foyer avec le parent connecté comme premier membre.
  PendingWrite<String> createFamily({
    required String name,
    required String displayName,
    required ParentRole role,
    int colorValue = 0xFF87A96B,
  }) {
    final familyId = const Uuid().v4();
    final now = _clock();
    final batch = firestore.batch();
    batch.set(
      _families.doc(familyId),
      Family(id: familyId, name: name, createdBy: uid, createdAt: now).toMap(),
    );
    batch.set(
      _members(familyId).doc(uid),
      Member(
        uid: uid,
        displayName: displayName,
        role: role,
        colorValue: colorValue,
        joinedAt: now,
      ).toMap(),
    );
    batch.set(_user, {'familyId': familyId, 'kind': MemberKind.parent.name});
    return PendingWrite(
      familyId,
      _commit(batch, 'Impossible de créer la famille.'),
    );
  }

  String _newCode() => List.generate(
    6,
    (_) => _alphabet[_random.nextInt(_alphabet.length)],
  ).join();

  /// Crée un code pour le second parent ([MemberKind.parent]) ou pour un invité.
  PendingWrite<Invite> createInvite({
    required String familyId,
    MemberKind kind = MemberKind.parent,
    String label = '',
    GuestScope? scope,
  }) {
    final invite = Invite(
      code: _newCode(),
      familyId: familyId,
      createdBy: uid,
      expiresAt: _clock().add(inviteValidity),
      kind: kind,
      label: label,
      scope: kind == MemberKind.guest ? (scope ?? const GuestScope()) : null,
    );
    final batch = firestore.batch()
      ..set(_invites.doc(invite.code), invite.toMap());
    return PendingWrite(
      invite,
      _commit(batch, 'Impossible de créer l’invitation.'),
    );
  }

  /// Rejoint une famille avec un code. Demande le réseau (le code est vérifié
  /// en ligne), contrairement aux autres saisies.
  Future<Member> join({
    required String code,
    required String displayName,
    ParentRole role = ParentRole.parent,
    int colorValue = 0xFF3B6E8F,
  }) async {
    final normalized = code.trim().toUpperCase().replaceAll(' ', '');
    final user = await _user.get();
    if (user.data()?['familyId'] != null) {
      throw const JoinException(JoinError.alreadyMember);
    }
    final d = await _invites.doc(normalized).get();
    if (!d.exists) throw const JoinException(JoinError.unknownCode);
    final invite = Invite.fromMap(
      normalized,
      d.data()!.cast<String, Object?>(),
    );
    if (invite.usedBy != null) throw const JoinException(JoinError.alreadyUsed);
    if (!invite.isValidAt(_clock())) {
      throw const JoinException(JoinError.expired);
    }

    final member = Member(
      uid: uid,
      displayName: displayName.isNotEmpty ? displayName : invite.label,
      role: invite.kind == MemberKind.guest ? ParentRole.autre : role,
      colorValue: colorValue,
      joinedAt: _clock(),
      kind: invite.kind,
      scope: invite.scope,
      inviteCode: normalized,
    );
    final batch = firestore.batch();
    batch.set(_members(invite.familyId).doc(uid), member.toMap());
    batch.set(_user, {'familyId': invite.familyId, 'kind': invite.kind.name});
    batch.update(_invites.doc(normalized), {'usedBy': uid});
    await batch.commit();
    return member;
  }

  Stream<List<Member>> watchMembers(String familyId) => _members(familyId)
      .snapshots()
      .map(
        (s) =>
            s.docs
                .map(
                  (d) => Member.fromMap(d.id, d.data().cast<String, Object?>()),
                )
                .toList()
              ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt)),
      );

  /// Confie un RDV à un invité (il accompagne l'enfant) jusqu'à [until].
  PendingWrite<void> grantAppointment({
    required String familyId,
    required Member guest,
    required String appointmentId,
    required DateTime until,
  }) {
    return _setAccess(
      familyId,
      guest.uid,
      appointmentId,
      Timestamp.fromDate(until),
      'Impossible de confier le RDV.',
    );
  }

  /// Ferme l'accès d'un invité à un RDV (fait automatiquement à la
  /// validation du compte-rendu par [closeAppointmentForGuests]).
  PendingWrite<void> revokeAppointment({
    required String familyId,
    required Member guest,
    required String appointmentId,
  }) {
    return _setAccess(
      familyId,
      guest.uid,
      appointmentId,
      FieldValue.delete(),
      'Impossible de retirer l’accès au RDV.',
    );
  }

  /// Retire l'accès au RDV pour tous les invités qui l'avaient.
  Future<void> closeAppointmentForGuests({
    required String familyId,
    required String appointmentId,
  }) async {
    final snap = await _members(familyId)
        .where('kind', isEqualTo: MemberKind.guest.name)
        .get();
    final batch = firestore.batch();
    var any = false;
    for (final d in snap.docs) {
      final m = Member.fromMap(d.id, d.data().cast<String, Object?>());
      if (m.scope?.appointmentAccess.containsKey(appointmentId) ?? false) {
        batch.update(d.reference, {
          'scope.appointmentAccess.$appointmentId': FieldValue.delete(),
        });
        any = true;
      }
    }
    if (any) await _commit(batch, 'Impossible de fermer l’accès des invités.');
  }

  /// Retire complètement un invité de la famille.
  PendingWrite<void> removeGuest({
    required String familyId,
    required Member guest,
  }) {
    assert(!guest.isParent, 'Un parent ne peut pas être retiré ainsi.');
    final batch = firestore.batch()..delete(_members(familyId).doc(guest.uid));
    return PendingWrite(
      null,
      _commit(batch, 'Impossible de retirer cette personne.'),
    );
  }

  /// Écrit un seul RDV dans le périmètre de l'invité (les ids de RDV sont des
  /// uuid, sans point, donc utilisables dans un chemin de champ).
  PendingWrite<void> _setAccess(
    String familyId,
    String guestUid,
    String appointmentId,
    Object value,
    String message,
  ) {
    final batch = firestore.batch()
      ..update(_members(familyId).doc(guestUid), {
        'scope.appointmentAccess.$appointmentId': value,
      });
    return PendingWrite(null, _commit(batch, message));
  }

  Future<void> _commit(WriteBatch batch, String message) {
    final f = batch.commit();
    f.catchError((Object e) => errors.report(message, e));
    return f;
  }
}

/// Raccourci pour les écrans : un invité peut-il voir les données de cet enfant ?
bool memberCanSeeChild(Member m, String childId) =>
    m.isParent || (m.scope?.childIds.contains(childId) ?? false);

/// Date de fin par défaut d'un accès à un RDV : le lendemain soir.
DateTime defaultAppointmentAccessEnd(DateTime appointmentStart) => DateTime(
  appointmentStart.year,
  appointmentStart.month,
  appointmentStart.day + 1,
  23,
  59,
);
