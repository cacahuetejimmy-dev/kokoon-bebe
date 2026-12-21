import 'entity.dart';

/// `tasks` : « À faire ensemble ».
class SharedTask extends Entity {
  const SharedTask(
    super.meta, {
    required this.title,
    this.done = false,
    this.doneBy,
    this.doneAt,
  });
  final String title;
  final bool done;
  final String? doneBy;
  final DateTime? doneAt;

  @override
  Map<String, Object?> toFields() => {
    'title': title,
    'done': done,
    'doneBy': doneBy,
    'doneAt': writeDate(doneAt),
  };

  static SharedTask fromMap(EntityMeta meta, Map<String, Object?> m) =>
      SharedTask(
        meta,
        title: m['title'] as String? ?? '',
        done: m['done'] == true,
        doneBy: m['doneBy'] as String?,
        doneAt: readDate(m['doneAt']),
      );
}

enum TimerKind { feeding, sleep, observation }

/// `timers` : chrono en cours, visible en direct par l'autre parent.
/// Quand il s'arrête, il devient un événement du journal et le chrono est supprimé.
class ActiveTimer extends Entity {
  const ActiveTimer(
    super.meta, {
    required this.childId,
    required this.kind,
    required this.startedAt,
    this.pausedAt,
    this.payload = const {},
  });
  final String childId;
  final TimerKind kind;
  final DateTime startedAt;
  final DateTime? pausedAt;

  /// Données propres au chrono (ex. segments de tétée en cours).
  final Map<String, Object?> payload;

  @override
  Map<String, Object?> toFields() => {
    'childId': childId,
    'kind': kind.name,
    'startedAt': writeDate(startedAt),
    'pausedAt': writeDate(pausedAt),
    'payload': payload,
  };

  static ActiveTimer fromMap(EntityMeta meta, Map<String, Object?> m) =>
      ActiveTimer(
        meta,
        childId: m['childId'] as String? ?? '',
        kind: readEnum(TimerKind.values, m['kind'], TimerKind.observation),
        startedAt: readDate(m['startedAt']) ?? meta.createdAt,
        pausedAt: readDate(m['pausedAt']),
        payload: (m['payload'] as Map?)?.cast<String, Object?>() ?? const {},
      );
}

enum ChangeAction { create, update, delete, restore, purge }

/// `history` : trace de chaque écriture. Jamais d'écrasement silencieux :
/// l'ancienne valeur de chaque champ modifié est gardée ici.
class ChangeRecord {
  const ChangeRecord({
    required this.id,
    required this.collection,
    required this.docId,
    required this.action,
    required this.by,
    required this.at,
    this.changes = const {},
    this.summary,
  });

  final String id;
  final String collection;
  final String docId;
  final ChangeAction action;
  final String by;
  final DateTime at;

  /// champ -> {from, to}
  final Map<String, Map<String, Object?>> changes;

  /// Libellé court pour le fil d'activité (ex. le texte de la question).
  final String? summary;

  Map<String, Object?> toMap() => {
    'id': id,
    'collection': collection,
    'docId': docId,
    'action': action.name,
    'by': by,
    'at': writeDate(at),
    'changes': changes,
    'summary': summary,
  };

  factory ChangeRecord.fromMap(String id, Map<String, Object?> m) =>
      ChangeRecord(
        id: id,
        collection: m['collection'] as String? ?? '',
        docId: m['docId'] as String? ?? '',
        action: readEnum(ChangeAction.values, m['action'], ChangeAction.update),
        by: m['by'] as String? ?? '',
        at: readDate(m['at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        changes: ((m['changes'] as Map?) ?? const {}).map(
          (k, v) => MapEntry(
            k as String,
            (v as Map? ?? const {}).cast<String, Object?>(),
          ),
        ),
        summary: m['summary'] as String?,
      );
}
