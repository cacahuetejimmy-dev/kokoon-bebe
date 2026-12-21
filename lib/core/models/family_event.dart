import 'entity.dart';
import 'treatment.dart';

/// Catégorie d'un événement du calendrier familial, avec sa couleur.
/// Les parents peuvent créer les leurs (nom + couleur).
class EventCategory {
  const EventCategory(this.key, this.label, this.color);
  final String key;
  final String label;
  final int color;

  static const builtIn = [
    EventCategory('vacances', 'Vacances', 0xFF4E8FB8),
    EventCategory('fermeture', 'Fermeture crèche', 0xFFC0703A),
    EventCategory('garde', 'Garde occasionnelle', 0xFF8B6BB8),
    EventCategory('sortie', 'Sortie', 0xFF5E9E6E),
    EventCategory('anniversaire', 'Anniversaire', 0xFFD0567A),
    EventCategory('autre', 'Autre', 0xFF7A8070),
  ];

  static EventCategory of(
    String key, [
    List<EventCategory> custom = const [],
  ]) =>
      [...builtIn, ...custom].where((c) => c.key == key).firstOrNull ??
      builtIn.last;
}

/// `events` : période ou moment du calendrier familial (vacances, fermeture
/// de crèche, sortie…). Peut changer qui garde l'enfant ces jours-là.
class FamilyEvent extends Entity {
  const FamilyEvent(
    super.meta, {
    required this.title,
    required this.category,
    required this.start,
    required this.end,
    this.childIds = const [],
    this.allDay = true,
    this.keeper,
  });

  final String title;
  final String category;
  final DateTime start;

  /// Fin incluse (jour entier) ou heure de fin.
  final DateTime end;

  /// Enfants concernés ; vide = toute la famille.
  final List<String> childIds;
  final bool allDay;

  /// Qui garde pendant l'événement (ex. mamie pendant la fermeture de la crèche).
  final Giver? keeper;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  bool covers(DateTime day) =>
      !_day(day).isBefore(_day(start)) && !_day(day).isAfter(_day(end));

  bool concerns(String childId) =>
      childIds.isEmpty || childIds.contains(childId);

  @override
  Map<String, Object?> toFields() => {
    'title': title,
    'category': category,
    'start': writeDate(start),
    'end': writeDate(end),
    'childIds': childIds,
    'allDay': allDay,
    'keeper': keeper?.name,
  };

  static FamilyEvent fromMap(EntityMeta meta, Map<String, Object?> m) {
    final start = readDate(m['start']) ?? meta.createdAt;
    return FamilyEvent(
      meta,
      title: m['title'] as String? ?? '',
      category: m['category'] as String? ?? 'autre',
      start: start,
      end: readDate(m['end']) ?? start,
      childIds: readStrings(m['childIds']),
      allDay: m['allDay'] != false,
      keeper: m['keeper'] == null
          ? null
          : readEnum(Giver.values, m['keeper'], Giver.parents),
    );
  }
}

/// Qui garde [childId] le jour [day] : un événement qui l'indique (vacances,
/// fermeture…) l'emporte sur la semaine type.
Giver keeperOn({
  required String childId,
  required DateTime day,
  required Giver Function(DateTime) weekly,
  required List<FamilyEvent> events,
}) {
  for (final e in events) {
    if (e.keeper != null && e.concerns(childId) && e.covers(day)) {
      return e.keeper!;
    }
  }
  return weekly(day);
}

/// Qui donne une prise ce jour-là. « Selon la garde » : la personne qui garde
/// pour les prises de journée (midi, goûter), les parents matin et soir.
Giver resolveGiver({
  required Giver planned,
  required DoseSlot slot,
  required Giver keeper,
}) {
  if (planned != Giver.selonGarde) return planned;
  return slot.daytime ? keeper : Giver.parents;
}

/// `categories` : catégorie créée par les parents (« Piscine », « Baby-gym »…).
class CustomCategory extends Entity {
  const CustomCategory(super.meta, {required this.label, required this.color});
  final String label;
  final int color;

  EventCategory get asCategory => EventCategory(id, label, color);

  @override
  Map<String, Object?> toFields() => {'label': label, 'color': color};

  static CustomCategory fromMap(EntityMeta meta, Map<String, Object?> m) =>
      CustomCategory(
        meta,
        label: m['label'] as String? ?? '',
        color: readInt(m['color']) ?? 0xFF7A8070,
      );
}
