import 'test_clock.dart';

import 'package:flutter_test/flutter_test.dart';

import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('nounou : accueil limité, prise de midi, transmission', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(asGuest: true),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();

    expect(find.text('Bonjour Nounou Sarah'), findsOneWidget);
    expect(find.textContaining('Vous gardez Lou'), findsOneWidget);
    // Pas d'Emma ni d'onglets du dossier.
    expect(find.textContaining('Emma'), findsNothing);
    expect(find.text('Questions'), findsNothing);
    // RDV confié.
    await tester.scrollUntilVisible(
      find.text('Vous accompagnez ce RDV'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Vous accompagnez ce RDV'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Transmettre aux parents'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Transmettre aux parents'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.textContaining('Sieste'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sieste de 1 h'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.text('Envoyé aux parents.'), findsOneWidget);
    final sent = await tester.runAsync(
      () => session.transmissions.watchItems().first,
    );
    expect(sent!.any((t) => t.text == 'Sieste de 1 h'), isTrue);
  });

  testWidgets('parents : nouvelles de la nounou et « Qui accompagne ? »', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Transmissions (2)'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.textContaining('Transmissions (2)'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
