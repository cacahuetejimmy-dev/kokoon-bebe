import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/app/fullscreen_io.dart';
import 'package:kokoon_bebe/app/landscape.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/agenda/appointment_screen.dart';
import 'package:kokoon_bebe/features/coach/coach.dart';
import 'package:kokoon_bebe/features/consultation/consultation_screen.dart';
import 'package:kokoon_bebe/features/help/help_screen.dart';
import 'package:kokoon_bebe/features/journal/dictation_panel.dart';
import 'package:kokoon_bebe/features/settings/settings_screen.dart';
import 'package:kokoon_bebe/features/treatments/treatments_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void _turn(WidgetTester tester, double w, double h) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = Size(w * 3, h * 3);
}

Future<void> _start(WidgetTester tester, double w, double h) async {
  SharedPreferences.setMockInitialValues({});
  _turn(tester, w, h);
  addTearDown(tester.view.reset);
  final session = await tester.runAsync(
    () => createDemoSession(clock: morningClock()),
  );
  await tester.pumpWidget(KokoonApp(session: session!));
  await tester.pumpAndSettle(const Duration(milliseconds: 500));
}

void main() {
  // Les vraies polices : celle des tests est deux fois plus large.
  setUpAll(() async {
    for (final f in ['Inter', 'Nunito']) {
      final loader = FontLoader(f);
      for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
        loader.addFont(rootBundle.load('assets/fonts/$f-$w.ttf'));
      }
      await loader.load();
    }
  });
  for (final (w, h) in [(844.0, 390.0), (640.0, 360.0), (667.0, 320.0)]) {
    testWidgets('tous les écrans tiennent couchés : $w x $h', (tester) async {
      await _start(tester, w, h);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      for (final t in ['questions', 'agenda', 'dossier', 'sos', 'home']) {
        final tab = find.byWidgetPredicate(
          (w) => w is CoachTarget && w.id == 'tab-$t',
        );
        await tester.ensureVisible(tab);
        await tester.pumpAndSettle();
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: t);
      }
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      for (final page in <Widget>[
        const AppointmentScreen(appointmentId: 'rdv1'),
        const SettingsScreen(),
        const TreatmentsScreen(),
        const HelpScreen(),
      ]) {
        nav.push(MaterialPageRoute<void>(builder: (_) => page));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$page');
        nav.pop();
        await tester.pumpAndSettle();
      }
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('tourner garde l’onglet, le plein écran suit la rotation', (
    tester,
  ) async {
    await _start(tester, 390, 844);
    expect(Fullscreen.active.value, isFalse);
    await tester.tap(find.text('RDV').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Garde'));
    await tester.pumpAndSettle();

    _turn(tester, 844, 390);
    await tester.pumpAndSettle();
    expect(Fullscreen.active.value, isTrue);
    expect(find.byType(BottomAppBar), findsNothing);
    expect(
      tester.widget<SideTabs>(find.byType(SideTabs).hitTestable().first).index,
      2,
    );

    _turn(tester, 390, 844);
    await tester.pumpAndSettle();
    expect(Fullscreen.active.value, isFalse);
    expect(find.byType(BottomAppBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quitter le plein écran est retenu', (tester) async {
    final modes = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        if (c.method == 'SystemChrome.setEnabledSystemUIMode') {
          modes.add(c.arguments);
        }
        return null;
      },
    );
    await _start(tester, 844, 390);
    expect(modes.last, 'SystemUiMode.immersiveSticky');
    await tester.tap(find.byTooltip('Quitter le plein écran').hitTestable());
    await tester.pumpAndSettle();
    expect(modes.last, 'SystemUiMode.edgeToEdge');
    _turn(tester, 390, 844);
    await tester.pumpAndSettle();
    _turn(tester, 844, 390);
    await tester.pumpAndSettle();
    expect(Fullscreen.active.value, isFalse);
  });

  testWidgets('tourner pendant une consultation ne l’interrompt pas', (
    tester,
  ) async {
    await _start(tester, 390, 844);
    final ctx = tester.element(find.byType(BottomAppBar));
    startConsultationFromShortcut(ctx);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Démarrer maintenant'));
    await tester.tap(find.text('Démarrer maintenant'));
    await tester.pumpAndSettle();
    _turn(tester, 844, 390);
    await tester.pumpAndSettle();
    expect(find.text('En consultation'), findsOneWidget);
    expect(tester.takeException(), isNull);
    _turn(tester, 640, 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Non, sans audio'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    expect(find.text('Compte-rendu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la dictée à Koko tient couchée', (tester) async {
    await _start(tester, 667, 320);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    openDictation(nav.overlay!.context, 'lou');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('J’ai fini').hitTestable());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer les 4').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
