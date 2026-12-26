import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

Finder get _vertical => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

void main() {
  testWidgets('traitements : cocher une prise, ajouter un traitement', (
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

    // Vitamine D (donnée par Papa) + Amoxicilline matin/midi/soir.
    await tester.scrollUntilVisible(
      find.textContaining('Traitements du jour'),
      200,
      scrollable: _vertical,
    );
    expect(find.text('Traitements du jour · 1/4'), findsOneWidget);
    await tester.drag(_vertical, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Traitements du jour · 1/4'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Donné par Papa'),
      200,
      scrollable: _vertical,
    );
    expect(find.textContaining('Donné par Papa'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Marquer comme donné').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Marquer comme donné').first);
    await tester.pumpAndSettle();
    expect(find.text('Traitements du jour · 2/4'), findsOneWidget);

    await tester.ensureVisible(
      find.text('Qui donne quoi, tous les traitements'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qui donne quoi, tous les traitements'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Qui donne'));
    await tester.pumpAndSettle();
    expect(
      find.text('PARENTS'),
      findsNothing,
    ); // libellés de carte, pas de section
    expect(find.text('Parents'), findsWidgets);

    await tester.tap(find.text('Traitement'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Doliprane');
    await tester.enterText(find.byType(TextField).at(1), '1 dose-poids');
    await tester.tap(find.text('Soir'));
    await tester.pump();
    await tester.ensureVisible(find.text('Ajouter le traitement'));
    await tester.tap(find.text('Ajouter le traitement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tous'));
    await tester.pumpAndSettle();
    expect(find.text('Doliprane · 1 dose-poids'), findsOneWidget);
  });
}
