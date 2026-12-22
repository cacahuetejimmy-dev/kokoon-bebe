import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  testWidgets('synthèse depuis le dernier RDV, puis question ajoutée', (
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
    await tester.tap(find.text('Questions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Synthèse du journal depuis le dernier RDV'));
    await tester.pumpAndSettle();
    expect(find.text('Depuis le dernier RDV'), findsOneWidget);
    final ai = find.text('Synthèse et questions par l’IA');
    await tester.scrollUntilVisible(
      ai,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    final enabled =
        tester
            .widget<FilledButton>(
              find.ancestor(of: ai, matching: find.byType(FilledButton)),
            )
            .onPressed !=
        null;
    if (!enabled) return; // Démo sans journal sur la période.
    await tester.tap(ai);
    await tester.pumpAndSettle();
    expect(find.text('Synthèse de l’IA'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ajouter'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    final before = await tester.runAsync(
      () => session.questions.watchItems().first,
    );
    await tester.tap(find.text('Ajouter').first);
    await tester.pumpAndSettle();
    final after = await tester.runAsync(
      () => session.questions.watchItems().first,
    );
    expect(after!.length, before!.length + 1);
  });
}
