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
    expect(find.text('AVANT LE RDV'), findsOneWidget);
    expect(find.textContaining('patch du vaccin'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 3500));
    expect(find.text('LE JOUR DU RDV'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    expect(done, isTrue);
  });

  testWidgets('ouverture : un geste la passe', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: SplashView(onDone: () => done++)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Kokoon Bébé'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(done, 1);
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
    await tester.tap(find.text('Kokoon Bébé'));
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
    expect(find.text('AVANT LE RDV'), findsOneWidget);
    // Environ 6 secondes en tout, puis le menu.
    await tester.pump(const Duration(milliseconds: 3500));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    expect(p.getInt('intro_next_scene'), 1);
  });
}
