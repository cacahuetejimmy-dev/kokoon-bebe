import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  testWidgets('bilan du mois : garde, RDV, calendrier', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    await tester.tap(find.text('RDV').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bilan du mois'));
    await tester.pumpAndSettle();
    expect(find.text('Garde'), findsOneWidget);
    expect(find.text('Rendez-vous'), findsOneWidget);
    expect(find.text('Crèche'), findsOneWidget);
    await tester.tap(find.byTooltip('Mois suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Calendrier'), findsOneWidget);
  });
}
