import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';

import 'test_clock.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('accueil, ajout d’une question, agenda et fiche RDV', (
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

    expect(find.text('Lou'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('4 questions en attente'),
      150,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Prochain RDV'), findsOneWidget);
    expect(find.text('4 questions en attente'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Noter une question pour le pédiatre'),
      150,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Noter une question pour le pédiatre'),
      150,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await centerOn(tester, find.text('Noter une question pour le pédiatre'));
    await tester.tap(find.text('Noter une question pour le pédiatre'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Quand commencer la diversification ?',
    );
    await tester.tap(find.text('Alimentation'));
    await tester.pump();
    await tester.tap(find.text('Ajouter la question'));
    await tester.pumpAndSettle();
    expect(find.text('5 questions en attente'), findsOneWidget);

    await tester.tap(find.text('RDV').last);
    await tester.pumpAndSettle();
    expect(find.text('Dr Paul Roux · ORL'), findsOneWidget);

    await tester.tap(find.text('Dr Claire Martin · Pédiatre').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Avant de partir (0/4)'), findsOneWidget);
    await tester.tap(find.text('Poser les patchs anesthésiants'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Avant de partir (1/4)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Quand commencer la diversification ?'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Quand commencer la diversification ?'), findsOneWidget);
  });
}
