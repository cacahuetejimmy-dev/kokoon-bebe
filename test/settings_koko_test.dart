import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/theme.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  testWidgets('Koko sur l’accueil, réglages du menu et de l’assistant', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();

    await showOnHome(tester, find.text('Koko, votre assistant'));
    expect(find.text('Koko, votre assistant'), findsWidgets);
    await tester.fling(
      find.byType(ListView).first,
      const Offset(0, 3000),
      9000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dossier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rappels et assistant'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byType(TextField),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.enterText(find.byType(TextField), 'Plume');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await showOnHome(tester, find.text('Plume, votre assistant'));
    expect(find.text('Plume, votre assistant'), findsWidgets);
    expect(session.prefs.showDossier, isFalse);
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Dossier'),
      ),
      findsNothing,
    );
  });

  testWidgets('demander à Koko, puis ouvrir et quitter la démo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();

    await showOnHome(tester, find.text('Demander'));
    await tester.tap(find.text('Demander').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Que dois-je emporter au RDV ?'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final answer = find.textContaining('carte Vitale');
    expect(answer, findsOneWidget);
    Navigator.of(tester.element(answer)).pop();
    await tester.pumpAndSettle();
    await tester.fling(
      find.byType(ListView).first,
      const Offset(0, 3000),
      9000,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    // Apparence : changer d'ambiance reconstruit l'app en sombre.
    await tester.tap(find.text('Sombre'));
    await tester.pumpAndSettle();
    expect(KColors.dark, isTrue);
    await tester.tap(find.text('Pro'));
    await tester.pumpAndSettle();
    expect(KColors.dark, isFalse);
    await tester.scrollUntilVisible(
      find.text('Essayer la version démo'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Essayer la version démo'));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Version démo : exemples'), findsOneWidget);

    // Le menu Maman / Papa : on voit la même famille côté Papa.
    await tester.tap(find.byTooltip('Changer de personne'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Papa').last);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(
      find.textContaining(RegExp(r'^Bon(jour|soir) Papa$')),
      findsOneWidget,
    );

    await tester.tap(find.text('Quitter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Version démo : exemples'), findsNothing);
    expect(find.text('Réglages'), findsOneWidget);
  });
}
