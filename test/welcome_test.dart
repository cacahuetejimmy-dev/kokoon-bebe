import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/features/welcome/welcome.dart';
import 'package:material_ui/material_ui.dart';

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
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('AVANT LE RDV'), findsOneWidget);
    expect(find.textContaining('patch du vaccin'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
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
}
