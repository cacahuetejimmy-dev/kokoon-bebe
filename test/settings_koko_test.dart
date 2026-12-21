import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Koko sur l’accueil, réglages du menu et de l’assistant', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(createDemoSession);
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();

    expect(find.text('Koko'), findsOneWidget);
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dossier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assistant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Plume');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Plume'), findsOneWidget);
    expect(session.prefs.showDossier, isFalse);
    expect(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Dossier'),
      ),
      findsNothing,
    );
  });
}
