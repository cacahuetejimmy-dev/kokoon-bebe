import 'entity.dart';

/// Type d'événement du journal quotidien.
/// Tous les événements sont rangés dans une seule collection
/// `families/{familyId}/journal`, ce qui donne une chronologie unique,
/// filtrable par `kind` et par date.
enum JournalKind {
  feeding,
  bottle,
  sleep,
  diaper,
  temperature,
  medication,
  note,
  meal,
}

enum Breast { left, right }

enum MilkType { maternel, infantile, autre }

enum StoolAspect { normal, liquide, dur, glaireux, sang, autre }

/// Un segment de tétée : un sein, de [start] à [end] (null = en cours).
class FeedingSegment {
  const FeedingSegment({required this.breast, required this.start, this.end});
  final Breast breast;
  final DateTime start;
  final DateTime? end;

  Duration durationAt(DateTime now) => (end ?? now).difference(start);

  Map<String, Object?> toMap() => {
    'breast': breast.name,
    'start': writeDate(start),
    'end': writeDate(end),
  };

  factory FeedingSegment.fromMap(Map<String, Object?> m) => FeedingSegment(
    breast: readEnum(Breast.values, m['breast'], Breast.left),
    start: readDate(m['start']) ?? DateTime.fromMillisecondsSinceEpoch(0),
    end: readDate(m['end']),
  );
}

/// Base commune : chaque événement a un enfant, un début, une fin éventuelle
/// et une observation libre.
sealed class JournalEntry extends Entity {
  const JournalEntry(
    super.meta, {
    required this.childId,
    required this.startedAt,
    this.endedAt,
    this.comment,
  });

  final String childId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? comment;

  JournalKind get kind;

  Map<String, Object?> kindFields();

  @override
  Map<String, Object?> toFields() => {
    'kind': kind.name,
    'childId': childId,
    'startedAt': writeDate(startedAt),
    'endedAt': writeDate(endedAt),
    'comment': comment,
    ...kindFields(),
  };

  static JournalEntry fromMap(EntityMeta meta, Map<String, Object?> m) {
    final childId = m['childId'] as String? ?? '';
    final startedAt = readDate(m['startedAt']) ?? meta.createdAt;
    final endedAt = readDate(m['endedAt']);
    final comment = m['comment'] as String?;
    switch (readEnum(JournalKind.values, m['kind'], JournalKind.note)) {
      case JournalKind.feeding:
        final segs = (m['segments'] as List? ?? const [])
            .whereType<Map>()
            .map((s) => FeedingSegment.fromMap(s.cast<String, Object?>()))
            .toList();
        return FeedingSession(
          meta,
          childId: childId,
          startedAt: startedAt,
          endedAt: endedAt,
          comment: comment,
          segments: segs,
        );
      case JournalKind.bottle:
        return BottleFeed(
          meta,
          childId: childId,
          startedAt: startedAt,
          endedAt: endedAt,
          comment: comment,
          plannedMl: readInt(m['plannedMl']),
          drunkMl: readInt(m['drunkMl']),
          milk: readEnum(MilkType.values, m['milk'], MilkType.infantile),
        );
      case JournalKind.sleep:
        return SleepSession(
          meta,
          childId: childId,
          startedAt: startedAt,
          endedAt: endedAt,
          comment: comment,
        );
      case JournalKind.diaper:
        return DiaperChange(
          meta,
          childId: childId,
          startedAt: startedAt,
          comment: comment,
          pee: m['pee'] == true,
          stool: m['stool'] == true,
          stoolAspect: m['stoolAspect'] == null
              ? null
              : readEnum(
                  StoolAspect.values,
                  m['stoolAspect'],
                  StoolAspect.autre,
                ),
        );
      case JournalKind.temperature:
        return TemperatureReading(
          meta,
          childId: childId,
          startedAt: startedAt,
          comment: comment,
          celsius: readDouble(m['celsius']) ?? 0,
          method: m['method'] as String?,
        );
      case JournalKind.medication:
        return MedicationDose(
          meta,
          childId: childId,
          startedAt: startedAt,
          comment: comment,
          name: m['name'] as String? ?? '',
          dose: m['dose'] as String? ?? '',
          treatmentId: m['treatmentId'] as String?,
        );
      case JournalKind.meal:
        return SolidMeal(
          meta,
          childId: childId,
          startedAt: startedAt,
          comment: comment,
          food: m['food'] as String? ?? '',
          amount: m['amount'] as String?,
        );
      case JournalKind.note:
        return JournalNote(
          meta,
          childId: childId,
          startedAt: startedAt,
          comment: comment,
        );
    }
  }
}

/// Tétée : succession de segments sein gauche / sein droit (les pauses sont les trous).
class FeedingSession extends JournalEntry {
  const FeedingSession(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.endedAt,
    super.comment,
    this.segments = const [],
  });
  final List<FeedingSegment> segments;

  @override
  JournalKind get kind => JournalKind.feeding;

  Duration totalAt(DateTime now) =>
      segments.fold(Duration.zero, (sum, s) => sum + s.durationAt(now));

  Duration breastAt(Breast b, DateTime now) => segments
      .where((s) => s.breast == b)
      .fold(Duration.zero, (sum, s) => sum + s.durationAt(now));

  @override
  Map<String, Object?> kindFields() => {
    'segments': segments.map((s) => s.toMap()).toList(),
  };
}

class BottleFeed extends JournalEntry {
  const BottleFeed(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.endedAt,
    super.comment,
    this.plannedMl,
    this.drunkMl,
    this.milk = MilkType.infantile,
  });
  final int? plannedMl;
  final int? drunkMl;
  final MilkType milk;

  @override
  JournalKind get kind => JournalKind.bottle;

  @override
  Map<String, Object?> kindFields() => {
    'plannedMl': plannedMl,
    'drunkMl': drunkMl,
    'milk': milk.name,
  };
}

class SleepSession extends JournalEntry {
  const SleepSession(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.endedAt,
    super.comment,
  });

  @override
  JournalKind get kind => JournalKind.sleep;

  @override
  Map<String, Object?> kindFields() => const {};
}

class DiaperChange extends JournalEntry {
  const DiaperChange(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.comment,
    this.pee = false,
    this.stool = false,
    this.stoolAspect,
  });
  final bool pee;
  final bool stool;
  final StoolAspect? stoolAspect;

  @override
  JournalKind get kind => JournalKind.diaper;

  @override
  Map<String, Object?> kindFields() => {
    'pee': pee,
    'stool': stool,
    'stoolAspect': stoolAspect?.name,
  };
}

class TemperatureReading extends JournalEntry {
  const TemperatureReading(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.comment,
    required this.celsius,
    this.method,
  });
  final double celsius;

  /// rectale, axillaire, frontale…
  final String? method;

  bool get isFever => celsius >= 38.0;

  @override
  JournalKind get kind => JournalKind.temperature;

  @override
  Map<String, Object?> kindFields() => {'celsius': celsius, 'method': method};
}

/// Prise de médicament (« donné par Maman à 20h05 »), éventuellement liée à un traitement.
class MedicationDose extends JournalEntry {
  const MedicationDose(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.comment,
    required this.name,
    required this.dose,
    this.treatmentId,
  });
  final String name;
  final String dose;
  final String? treatmentId;

  @override
  JournalKind get kind => JournalKind.medication;

  @override
  Map<String, Object?> kindFields() => {
    'name': name,
    'dose': dose,
    'treatmentId': treatmentId,
  };
}

class JournalNote extends JournalEntry {
  const JournalNote(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.comment,
  });

  @override
  JournalKind get kind => JournalKind.note;

  @override
  Map<String, Object?> kindFields() => const {};
}

/// Vrai repas (diversification) : ce qui a été mangé et la quantité.
class SolidMeal extends JournalEntry {
  const SolidMeal(
    super.meta, {
    required super.childId,
    required super.startedAt,
    super.comment,
    required this.food,
    this.amount,
  });
  final String food;

  /// « Tout », « La moitié », « Un peu », « Refusé ».
  final String? amount;

  @override
  JournalKind get kind => JournalKind.meal;

  @override
  Map<String, Object?> kindFields() => {'food': food, 'amount': amount};
}
