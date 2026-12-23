import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/help/help_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  test('chaque réponse d’aide est renseignée', () {
    for (final (title, _, entries) in helpSections) {
      expect(entries, isNotEmpty, reason: title);
      for (final e in entries) {
        expect(e.question.endsWith('?'), isTrue, reason: e.question);
        expect(e.answer.length, greaterThan(20), reason: e.question);
      }
    }
  });

  testWidgets('aide : recherche, puis visite guidée dans l’appli', (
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

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Aide : questions-réponses'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await centerOn(tester, find.text('Aide : questions-réponses'));
    await tester.tap(find.text('Aide : questions-réponses'));
    await tester.pumpAndSettle();
    expect(find.text('Aide et apprentissage'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tetee chrono');
    await tester.pumpAndSettle();
    expect(
      find.text('Comment fonctionne le chrono de tétée ?'),
      findsOneWidget,
    );
    expect(find.textContaining('mettre en pause'), findsOneWidget);
    expect(find.text('Comment ajouter un widget sur Android ?'), findsNothing);

    await tester.tap(find.text('Visite guidée pas à pas'));
    await tester.pumpAndSettle();
    expect(find.text('L’accueil, votre tableau de bord'), findsOneWidget);
  });
}
