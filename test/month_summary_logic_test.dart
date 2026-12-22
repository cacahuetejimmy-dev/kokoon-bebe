import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/models/entity.dart';
import 'package:kokoon_bebe/core/models/family_event.dart';
import 'package:kokoon_bebe/features/agenda/month_summary.dart';
import 'package:kokoon_bebe/features/family_data/family_data.dart';

void main() {
  test('fermeture : seuls les jours du lundi au vendredi comptent', () {
    // Vendredi 4 → lundi 7 décembre 2026 : 2 jours de semaine.
    final e = FamilyEvent(
      EntityMeta.create(id: 'f', by: 'maman', at: DateTime(2026, 12, 1)),
      title: 'Fermeture',
      category: 'fermeture',
      start: DateTime(2026, 12, 4),
      end: DateTime(2026, 12, 7),
      childIds: const [],
      allDay: true,
    );
    final data = FamilyData(
      children: const [],
      treatments: const [],
      doses: const [],
      carePlans: const [],
      events: [e],
      now: DateTime(2026, 12, 10),
    );
    final m = monthSummary(data, 'lou', DateTime(2026, 12));
    expect(m.eventDays['Fermeture crèche'], 2);
  });
}
