import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/app/session.dart';
import 'package:kokoon_bebe/core/models/pediatric.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/agenda/agenda_logic.dart';
import 'package:kokoon_bebe/features/agenda/appointment_screen.dart';
import 'package:kokoon_bebe/features/consultation/report_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

/// Le défaut signalé par Elodie le 26/12 : un RDV de février rangé dans les
/// RDV passés parce que son compte-rendu avait été validé avant l'heure.
void main() {
  Future<AppSession> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = (await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    ))!;
    await tester.pumpWidget(KokoonApp(session: s));
    await tester.pumpAndSettle();
    return s;
  }

  Future<PediatricOverview> overview(WidgetTester tester, AppSession s) async =>
      (await tester.runAsync(
        () async => PediatricOverview(
          appointments: await s.appointments.watchItems().first,
          practitioners: const {},
          questions: await s.questions.watchItems().first,
          now: s.clock(),
        ),
      ))!;

  Future<ConsultationReport> report(WidgetTester tester, AppSession s) async =>
      (await tester.runAsync(
        () async => (await s.consultations.get('rdv4'))!,
      ))!;

  /// Une consultation d'essai sur un RDV prévu dans plus de deux mois.
  Future<void> trial(WidgetTester tester, AppSession s) async {
    await tester.runAsync(() async {
      s.consultations.create(
        ConsultationReport(
          s.consultations.newMeta(id: 'rdv4'),
          childId: 'lou',
          consent: RecordingConsent.refused,
          startedAt: s.clock(),
          endedAt: s.clock(),
          conclusion: 'essai',
        ),
      );
      final q = (await s.questions.get('q1'))!;
      s.questions.update(q, {
        'status': QuestionStatus.asked.name,
        'answer': 'essai',
        'appointmentId': 'rdv4',
      });
    });
    await tester.pumpAndSettle();
  }

  Future<void> push(WidgetTester tester, Widget screen) async {
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> tapAndWait(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }
  }

  test('l’année s’affiche quand ce n’est pas l’année en cours', () {
    final now = DateTime(2026, 12, 26);
    expect(frDayIn(DateTime(2027, 2, 15), now), 'lundi 15 février 2027');
    expect(frDayIn(DateTime(2026, 12, 28), now), 'lundi 28 décembre');
  });

  testWidgets('valider un RDV à venir pour essayer : il reste à venir', (
    tester,
  ) async {
    final s = await open(tester);
    await trial(tester, s);
    await push(tester, const ReportScreen(appointmentId: 'rdv4'));
    await tapAndWait(tester, 'Valider et terminer le RDV');
    await tapAndWait(tester, 'Non, c’était un essai');

    final o = await overview(tester, s);
    expect(o.upcoming.map((a) => a.id), contains('rdv4'));
    expect(o.past.map((a) => a.id), isNot(contains('rdv4')));
    expect(o.byId('rdv4')!.status, AppointmentStatus.planned);
    final q = o.questions.firstWhere((q) => q.id == 'q1');
    expect((q.status, q.answer), (QuestionStatus.pending, null));
    final r = (await report(tester, s));
    expect((r.startedAt, r.endedAt, r.conclusion), (null, null, null));
    expect(r.consent, RecordingConsent.notAsked);
  });

  testWidgets('consultation avancée : le RDV prend sa vraie date', (
    tester,
  ) async {
    final s = await open(tester);
    await trial(tester, s);
    await push(tester, const ReportScreen(appointmentId: 'rdv4'));
    await tapAndWait(tester, 'Valider et terminer le RDV');
    await tapAndWait(tester, 'Oui, il a eu lieu');

    final o = await overview(tester, s);
    expect(o.past.map((a) => a.id), contains('rdv4'));
    expect(o.isToday(o.byId('rdv4')!), isTrue);
    final r = (await report(tester, s));
    expect((r.validated, r.conclusion), (true, 'essai'));
  });

  testWidgets('RDV déjà validé trop tôt : à venir, et réparable', (
    tester,
  ) async {
    final s = await open(tester);
    await trial(tester, s);
    await tester.runAsync(() async {
      s.appointments.update((await s.appointments.get('rdv4'))!, {
        'status': AppointmentStatus.done.name,
      });
      s.consultations.update((await s.consultations.get('rdv4'))!, {
        'validated': true,
      });
    });
    await tester.pumpAndSettle();
    final before = await overview(tester, s);
    expect(before.upcoming.map((a) => a.id), contains('rdv4'));
    expect(before.past.map((a) => a.id), isNot(contains('rdv4')));

    await push(tester, const AppointmentScreen(appointmentId: 'rdv4'));
    await tapAndWait(tester, 'Ce RDV est marqué terminé avant sa date');
    await tapAndWait(tester, 'Non, c’était un essai');
    expect(find.text('Ce RDV est marqué terminé avant sa date'), findsNothing);
    final o = await overview(tester, s);
    expect(o.byId('rdv4')!.status, AppointmentStatus.planned);
    expect((await report(tester, s)).validated, isFalse);
  });
}
