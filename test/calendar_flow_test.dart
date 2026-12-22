import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';

import 'test_clock.dart';

import 'package:shared_preferences/shared_preferences.dart';

Finder get _vertical => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

void main() {
  testWidgets('agenda : calendrier familial et garde', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Garde aujourd’hui'),
      200,
      scrollable: _vertical,
    );
    expect(find.text('Garde aujourd’hui'), findsOneWidget);

    await tester.tap(find.text('RDV').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calendrier'));
    await tester.pumpAndSettle();
    expect(find.text('RDV d’ici 2 mois'), findsOneWidget);
    // Vue mois par défaut, comme la maquette.
    expect(find.byTooltip('Mois suivant'), findsOneWidget);
    await tester.tap(find.text('Liste'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Crèche fermée'), findsWidgets);

    // Filtrer sur Emma : son anniversaire et son RDV, pas ceux de Lou.
    await tester.tap(find.text('Emma').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Crèche fermée'), findsNothing);
    expect(find.textContaining('Anniversaire d’Emma'), findsWidgets);

    await tester.tap(find.text('Garde'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Mercredi · Nounou'),
      200,
      scrollable: _vertical,
    );
    expect(find.textContaining('Mercredi · Nounou'), findsOneWidget);
    await tester.ensureVisible(find.textContaining('Mercredi · Nounou'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Mercredi · Nounou'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mamie').first);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mercredi · Mamie'), findsOneWidget);
  });
}
