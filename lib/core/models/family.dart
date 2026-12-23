import 'entity.dart';

/// Rôle affiché d'un membre de la famille.
enum ParentRole { maman, papa, parent, autre }

extension ParentRoleLabel on ParentRole {
  String get label => switch (this) {
    ParentRole.maman => 'Maman',
    ParentRole.papa => 'Papa',
    ParentRole.parent => 'Parent',
    ParentRole.autre => 'Autre',
  };
}

/// `families/{familyId}` : le foyer partagé par les deux parents.
class Family {
  const Family({
    required this.id,
    required this.name,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String createdBy;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'createdBy': createdBy,
    'createdAt': writeDate(createdAt),
  };

  factory Family.fromMap(String id, Map<String, Object?> m) => Family(
    id: id,
    name: m['name'] as String? ?? '',
    createdBy: m['createdBy'] as String? ?? '',
    createdAt:
        readDate(m['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
  );
}

/// Parent (accès complet) ou invité (nounou, mamie, crèche : accès limité).
enum MemberKind { parent, guest }

/// Ce qu'un invité peut voir. Tout le reste du dossier lui est fermé.
class GuestScope {
  const GuestScope({
    this.childIds = const [],
    this.transmissions = true,
    this.treatments = true,
    this.appointmentAccess = const {},
    this.role = 'nounou',
  });

  /// Rôle pour les prises « qui donne » : 'nounou', 'mamie' ou 'creche'.
  final String role;

  /// Enfants dont l'invité s'occupe.
  final List<String> childIds;

  /// Peut envoyer des transmissions (comportement, photo, message).
  final bool transmissions;

  /// Voit les prises qui lui sont attribuées et peut les cocher.
  final bool treatments;

  /// RDV confiés à l'invité (il accompagne l'enfant) : id du RDV → fin de l'accès.
  /// L'accès se ferme aussi dès que les parents valident le compte-rendu.
  final Map<String, DateTime> appointmentAccess;

  bool canOpenAppointment(String appointmentId, DateTime now) {
    final until = appointmentAccess[appointmentId];
    return until != null && now.isBefore(until);
  }

  GuestScope copyWith({
    List<String>? childIds,
    bool? transmissions,
    bool? treatments,
    Map<String, DateTime>? appointmentAccess,
    String? role,
  }) => GuestScope(
    role: role ?? this.role,
    childIds: childIds ?? this.childIds,
    transmissions: transmissions ?? this.transmissions,
    treatments: treatments ?? this.treatments,
    appointmentAccess: appointmentAccess ?? this.appointmentAccess,
  );

  Map<String, Object?> toMap() => {
    'childIds': childIds,
    'transmissions': transmissions,
    'treatments': treatments,
    'appointmentAccess': appointmentAccess.map(
      (k, v) => MapEntry(k, writeDate(v)),
    ),
    'role': role,
  };

  factory GuestScope.fromMap(Map<String, Object?>? m) {
    if (m == null) return const GuestScope();
    final access = <String, DateTime>{};
    final raw = m['appointmentAccess'];
    if (raw is Map) {
      raw.forEach((k, v) {
        final d = readDate(v);
        if (k is String && d != null) access[k] = d;
      });
    }
    return GuestScope(
      childIds: readStrings(m['childIds']),
      transmissions: m['transmissions'] != false,
      treatments: m['treatments'] != false,
      appointmentAccess: access,
      role: m['role'] as String? ?? 'nounou',
    );
  }
}

/// `families/{familyId}/members/{uid}` : un membre du foyer.
/// Le document existe = la personne a accès (vérifié par les règles de sécurité).
/// Un invité n'a accès qu'à ce que décrit son [scope].
class Member {
  const Member({
    required this.uid,
    required this.displayName,
    required this.role,
    required this.colorValue,
    required this.joinedAt,
    this.kind = MemberKind.parent,
    this.scope,
    this.inviteCode,
  });

  final MemberKind kind;

  /// Renseigné pour un invité.
  final GuestScope? scope;

  bool get isParent => kind == MemberKind.parent;

  final String uid;
  final String displayName;
  final ParentRole role;

  /// Couleur du badge d'auteur (ARGB).
  final int colorValue;
  final DateTime joinedAt;

  /// Code d'invitation utilisé pour rejoindre (absent pour le créateur).
  final String? inviteCode;

  String get label => displayName.isNotEmpty ? displayName : role.label;

  Map<String, Object?> toMap() => {
    'uid': uid,
    'displayName': displayName,
    'role': role.name,
    'color': colorValue,
    'joinedAt': writeDate(joinedAt),
    'kind': kind.name,
    if (scope != null) 'scope': scope!.toMap(),
    if (inviteCode != null) 'inviteCode': inviteCode,
  };

  factory Member.fromMap(String uid, Map<String, Object?> m) => Member(
    uid: uid,
    displayName: m['displayName'] as String? ?? '',
    role: readEnum(ParentRole.values, m['role'], ParentRole.parent),
    colorValue: readInt(m['color']) ?? 0xFF87A96B,
    joinedAt: readDate(m['joinedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    kind: readEnum(MemberKind.values, m['kind'], MemberKind.parent),
    scope: m['scope'] is Map
        ? GuestScope.fromMap((m['scope'] as Map).cast<String, Object?>())
        : null,
    inviteCode: m['inviteCode'] as String?,
  );
}

/// `invites/{code}` : code d'invitation (second parent ou invité), valable 7 jours,
/// utilisable une seule fois.
class Invite {
  const Invite({
    required this.code,
    required this.familyId,
    required this.createdBy,
    required this.expiresAt,
    this.kind = MemberKind.parent,
    this.label = '',
    this.scope,
    this.usedBy,
  });

  final String code;
  final String familyId;
  final String createdBy;
  final DateTime expiresAt;
  final MemberKind kind;

  /// Nom proposé pour la personne invitée (« Nounou Sophie »).
  final String label;
  final GuestScope? scope;
  final String? usedBy;

  bool isValidAt(DateTime now) => usedBy == null && now.isBefore(expiresAt);

  Map<String, Object?> toMap() => {
    'familyId': familyId,
    'createdBy': createdBy,
    'expiresAt': writeDate(expiresAt),
    'kind': kind.name,
    'label': label,
    if (scope != null) 'scope': scope!.toMap(),
    'usedBy': usedBy,
  };

  factory Invite.fromMap(String code, Map<String, Object?> m) => Invite(
    code: code,
    familyId: m['familyId'] as String? ?? '',
    createdBy: m['createdBy'] as String? ?? '',
    expiresAt:
        readDate(m['expiresAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    kind: readEnum(MemberKind.values, m['kind'], MemberKind.parent),
    label: m['label'] as String? ?? '',
    scope: m['scope'] is Map
        ? GuestScope.fromMap((m['scope'] as Map).cast<String, Object?>())
        : null,
    usedBy: m['usedBy'] as String?,
  );
}

/// Dans l'appli et les widgets, on dit « Papa » ou « Maman » plutôt que le
/// prénom du parent : c'est plus familial (« c'est Papa qui vient me
/// chercher »).
class FamilyWords {
  static final _byName = <String, String>{};

  /// Retient les prénoms des parents Maman / Papa.
  static void learn(Iterable<Member> people) {
    for (final m in people) {
      if (!m.isParent) continue;
      if (m.role != ParentRole.maman && m.role != ParentRole.papa) continue;
      final n = m.displayName.trim().toLowerCase();
      if (n.isNotEmpty) _byName[n] = m.role.label;
    }
  }

  /// « Jimy » → « Papa » si Jimy est le papa ; sinon inchangé.
  static String who(String name) => _byName[name.trim().toLowerCase()] ?? name;

  static String? whoOrNull(String? name) => name == null ? null : who(name);

  static void clear() => _byName.clear();
}
