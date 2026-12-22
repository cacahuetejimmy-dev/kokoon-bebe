import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/family_data/family_data.dart';
import 'package:kokoon_bebe/features/reminders/reminder_plan.dart';

void main() {
  test('rappels : départ du travail, prises et RDV de la semaine', () async {
    final s = await createDemoSession();
    final now = s.clock();
    final data = FamilyData(
      children: await s.children.watchItems().first,
      treatments: await s.treatments.watchItems().first,
      doses: await s.doses.watchItems().first,
      carePlans: await s.carePlans.watchItems().first,
      events: await s.events.watchItems().first,
      appointments: await s.appointments.watchItems().first,
      practitioners: await s.practitioners.watchItems().first,
      now: now,
    );
    final list = planReminders(data, meLabel: s.me.label, now: now, days: 21);
    expect(list.every((r) => r.at.isAfter(now)), isTrue);
    expect(list.map((r) => r.id).toSet().length, list.length);
    expect(list.any((r) => r.kind == ReminderKind.leave), isTrue);
    final none = planReminders(
      data,
      meLabel: s.me.label,
      now: now,
      leave: false,
      doses: false,
      appointments: false,
    );
    expect(none, isEmpty);
  });
}
