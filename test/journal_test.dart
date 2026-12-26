import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/models/journal.dart';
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
  testWidgets('journal : biberon, dodo puis réveil, change', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    final before = await tester.runAsync(
      () => session!.journal.watchItems().first,
    );
    final known = {for (final e in before!) e.id};
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Repas'),
      200,
      scrollable: _vertical,
    );
    // Au milieu de l'écran, hors de la zone du gros bouton Consulter.
    await centerOn(tester, find.text('Repas'));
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
    final bottles = all!.whereType<BottleFeed>().where(
      (b) => b.drunkMl == 120 && !known.contains(b.id),
    );
    expect(bottles.length, 1);
    expect(
      all.whereType<SleepSession>().every((s) => s.endedAt != null),
      isTrue,
    );
    expect(find.text('Journal du jour'), findsOneWidget);

    // Tétée : le chrono démarre au toucher du sein, puis Terminer.
    await tester.tap(find.text('Repas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tétée'));
    await tester.pumpAndSettle();
    expect(find.text('Touchez le sein pour lancer le chrono'), findsOneWidget);
    await tester.tap(find.text('Sein gauche'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('en cours'), findsOneWidget);
    await tester.tap(find.text('Sein droit'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    final after = await tester.runAsync(
      () => session.journal.watchItems().first,
    );
    final feeds = after!.whereType<FeedingSession>().where(
      (f) => f.segments.length == 2 && f.endedAt != null,
    );
    expect(feeds.length, 1);
    expect(feeds.first.segments.map((g) => g.breast), [
      Breast.left,
      Breast.right,
    ]);

    // Vrai repas.
    await tester.tap(find.text('Repas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vrai repas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Purée carottes');
    await tester.tap(find.text('La moitié'));
    await tester.tap(find.text('Noter'));
    await tester.pumpAndSettle();
    final last = await tester.runAsync(
      () => session.journal.watchItems().first,
    );
    expect(
      last!.whereType<SolidMeal>().where(
        (m) => m.food == 'Purée carottes' && m.amount == 'La moitié',
      ),
      hasLength(1),
    );
  });
}
