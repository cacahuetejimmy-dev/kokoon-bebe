import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/coach/coach.dart';
import 'package:kokoon_bebe/features/koko/koko_nav.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  testWidgets('leçon : le doigt montre le bouton et avance quand on appuie', (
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

    final nav = KokoNav.of(tester.element(find.byType(Scaffold).first))!;
    nav.lesson.value = lessons.firstWhere((l) => l.id == 'vaccin');
    await tester.pumpAndSettle();
    expect(find.text('Ouvrez le Dossier'), findsOneWidget);
    expect(find.byType(PointerGraphic), findsOneWidget);

    // On appuie vraiment sur l'onglet Dossier montré par le doigt.
    await tester.tap(find.text('Dossier').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Onglet Vaccins'), findsOneWidget);

    await tester.tap(find.text('Quitter'));
    await tester.pumpAndSettle();
    expect(find.text('Onglet Vaccins'), findsNothing);
  });
}
