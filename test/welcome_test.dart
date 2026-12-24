import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/features/welcome/welcome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('présentation en post-it : défile puis « Commencer »', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(home: IntroView(onDone: () => done = true)),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('patch du vaccin'), findsOneWidget);
    expect(find.textContaining('patch du vaccin'), findsOneWidget);
    expect(find.textContaining('petits boutons'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 4500));
    expect(find.textContaining('Je travaille samedi'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    expect(done, isTrue);
  });

  testWidgets('à chaque ouverture : un toucher passe au menu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const WelcomeGate(
        child: MaterialApp(home: Scaffold(body: Text('MENU'))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('MENU'), findsNothing);
    await tester.tapAt(const Offset(200, 400));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
  });

  testWidgets('sans toucher : Avant, Pendant, Après, puis l\'accueil', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    // Proportions d'un Android 1080 x 2404, avec barre d'état et de geste.
    tester.view.physicalSize = const Size(1080, 2404);
    tester.view.devicePixelRatio = 2.625;
    tester.view.padding = const FakeViewPadding(top: 126, bottom: 63);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const WelcomeGate(
        child: MaterialApp(home: Scaffold(body: Text('MENU'))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 2900));
    expect(find.text('Avant le RDV'), findsOneWidget);
    expect(find.textContaining('petits boutons'), findsOneWidget);
    // Le logo, au milieu, ne cache pas l'étape écrite dessous.
    final logo = tester.getRect(
      find.byWidgetPredicate(
        (w) =>
            w is CustomPaint &&
            w.painter.runtimeType.toString() == '_LogoDrawPainter',
      ),
    );
    final step = tester.getRect(find.text('Avant le RDV'));
    expect(step.top, greaterThanOrEqualTo(logo.bottom));
    expect(logo.center.dx, closeTo(1080 / 2.625 / 2, 2));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Pendant le RDV'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Après le RDV'), findsOneWidget);
    expect(find.text('MENU'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
    expect(find.text('Après le RDV'), findsNothing);
  });
}
