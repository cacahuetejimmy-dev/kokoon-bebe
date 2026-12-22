import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/models/journal.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder get _vertical => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

void main() {
  testWidgets('journal : biberon, dodo puis réveil, change', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(createDemoSession);
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Repas'),
      200,
      scrollable: _vertical,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Repas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dodo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Réveil'), findsOneWidget);
    await tester.tap(find.textContaining('Réveil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Noter'));
    await tester.pumpAndSettle();

    final all = await tester.runAsync(() => session.journal.watchItems().first);
    final bottles = all!.whereType<BottleFeed>().where((b) => b.drunkMl == 120);
    expect(bottles.length, 1);
    expect(
      all.whereType<SleepSession>().every((s) => s.endedAt != null),
      isTrue,
    );
    expect(find.text('Journal du jour'), findsOneWidget);
  });
}
