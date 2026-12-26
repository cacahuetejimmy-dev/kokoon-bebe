import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/koko/report_search.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  test('reconnaît une question sur un ancien RDV', () {
    for (final q in [
      'Qu’a dit le pédiatre sur la diversification ?',
      'Le docteur avait dit quoi pour le nez ?',
      'Que disait le dernier compte-rendu ?',
      'Quelles étaient les consignes ?',
    ]) {
      expect(asksAboutPast(q), isTrue, reason: q);
    }
    for (final q in [
      'Quelles questions poser au prochain RDV ?',
      'Que dois-je emporter au RDV ?',
      'Résume la semaine de mon bébé',
      'Qui garde demain ?',
    ]) {
      expect(asksAboutPast(q), isFalse, reason: q);
    }
  });

  testWidgets('recopie le bon passage, de cet enfant seulement', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      final s = await createDemoSession();
      final appts = await s.appointments.watchItems().first;
      final reports = await s.consultations.watchItems().first;
      final qs = await s.questions.watchItems().first;
      List<ReportHit> find(String q, [String child = 'lou']) => searchReports(
        question: q,
        childId: child,
        childName: 'Lou',
        appointments: appts,
        reports: reports,
        questions: qs,
      );
      expect(
        find('Qu’a dit le pédiatre pour le nez de Lou ?').first.text,
        startsWith('Avant chaque biberon'),
      );
      expect(find('Qu’a dit le pédiatre sur la marche ?'), isEmpty);
      expect(find('Qu’a dit le pédiatre pour le nez ?', 'emma'), isEmpty);
      // Sans sujet : le dernier compte-rendu.
      final last = find('Qu’a dit le pédiatre au dernier RDV ?');
      expect(last, isNotEmpty);
      expect(last.every((h) => h.appointment.id == 'rdvx'), isTrue);
    });
  });

  testWidgets('Koko cite le compte-rendu et l’ouvre', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: s!));
    await tester.pumpAndSettle();
    await showOnHome(tester, find.text('Demander'));
    await tester.tap(find.text('Demander').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Qu’a dit le pédiatre pour le nez ?',
    );
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Envoyer'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    final hit = find.textContaining('« Avant chaque biberon');
    expect(hit, findsOneWidget);
    expect(find.textContaining('pas encore validé'), findsWidgets);
    await tester.tap(hit);
    await tester.pumpAndSettle();
    expect(find.textContaining('Compte-rendu'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('« Résume la semaine » s’appuie sur le journal, quantités '
      'des biberons comprises', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: s!));
    await tester.pumpAndSettle();
    await showOnHome(tester, find.text('Demander'));
    await tester.tap(find.text('Demander').first);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Résume la semaine de mon bébé'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('le plus gros 180 ml'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
