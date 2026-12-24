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
    expect(find.textContaining('carnet de santé'), findsOneWidget);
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

  testWidgets('sans toucher : ouverture, présentation puis menu', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const WelcomeGate(
        child: MaterialApp(home: Scaffold(body: Text('MENU'))),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Touchez l’écran pour passer'), findsOneWidget);
    await tester.tapAt(const Offset(200, 400));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
  });

  testWidgets('ouvertures suivantes : un seul moment, à tour de rôle', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'intro_seen_all': true});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const WelcomeGate(
        child: MaterialApp(home: Scaffold(body: Text('MENU'))),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('patch du vaccin'), findsOneWidget);
    // Le logo, un moment, puis le menu : 7,5 secondes en tout.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    expect(p.getInt('intro_next_scene'), 1);
  });

  testWidgets('logo posé au-dessus de la frise, barre d\'état comprise', (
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
    await tester.pump(const Duration(seconds: 2));
    final logo = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint &&
          w.painter.runtimeType.toString() == '_LogoDrawPainter',
    );
    final r = tester.getRect(logo);
    final frise = tester.getRect(find.text('Avant le RDV'));
    expect(r.bottom, lessThanOrEqualTo(frise.top));
    expect(r.top, greaterThanOrEqualTo(126 / 2.625));
  });
}
