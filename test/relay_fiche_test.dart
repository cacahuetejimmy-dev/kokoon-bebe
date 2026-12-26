import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/app/session.dart';
import 'package:kokoon_bebe/core/models/pediatric.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/fiche/fiche_data.dart';
import 'package:kokoon_bebe/features/fiche/fiche_page.dart';
import 'package:kokoon_bebe/features/fiche/fiche_screen.dart';
import 'package:kokoon_bebe/features/relay/relay_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Jeudi 31 décembre 2026 : chez la nounou, Maman récupère à 17h30.
Future<AppSession> _start(
  WidgetTester tester,
  int h,
  int m, {
  Size size = const Size(390, 844),
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final s = await tester.runAsync(
    () => createDemoSession(clock: () => DateTime(2026, 12, 31, h, m)),
  );
  return s!;
}

void main() {
  setUpAll(() async {
    for (final (f, weights) in [
      ('Inter', ['Regular', 'SemiBold', 'Bold', 'ExtraBold']),
      ('Jakarta', ['ExtraBold']),
      ('Nunito', ['Regular', 'SemiBold', 'Bold', 'ExtraBold']),
    ]) {
      final loader = FontLoader(f);
      for (final w in weights) {
        loader.addFont(rootBundle.load('assets/fonts/$f-$w.ttf'));
      }
      await loader.load();
    }
  });

  for (final look in RelayLook.values) {
    for (final size in const [Size(360, 740), Size(740, 360)]) {
      testWidgets('relais ${look.name} ${size.width} : s’ouvre, « Bien reçu », '
          'ne revient plus', (tester) async {
        relayLook = look;
        addTearDown(() => relayLook = RelayLook.bilan);
        // Une minute par taille : le relais ne s'ouvre seul qu'une fois.
        final s = await _start(tester, 17, 35, size: size);
        await tester.pumpWidget(KokoonApp(session: s));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        if (find.byType(RelaySheet).evaluate().isEmpty) {
          await tester.tap(find.byType(RelayCard));
          await tester.pumpAndSettle();
        }
        expect(find.text('La journée de Lou'), findsWidgets);
        expect(find.textContaining('A tout fini'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Bien reçu'));
        await tester.pumpAndSettle();
        expect(find.byType(RelaySheet), findsNothing);
        expect(find.byType(RelayCard), findsNothing);
        expect(
          find.text('Relais reçu par Maman', skipOffstage: false),
          findsOneWidget,
        );
        final all = await tester.runAsync(() => s.relays.watchItems().first);
        expect(all!.single.id, 'lou_2026-12-31');
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('pas de relais en pleine journée de garde', (tester) async {
    final s = await _start(tester, 14, 0);
    await tester.pumpWidget(KokoonApp(session: s));
    await tester.pumpAndSettle();
    expect(find.byType(RelayCard), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final look in FicheLook.values) {
    testWidgets('fiche ${look.name} : une page, un vrai PDF', (tester) async {
      ficheLook = look;
      addTearDown(() => ficheLook = FicheLook.medical);
      final s = await _start(tester, 17, 35, size: const Size(595, 842));
      final d = await tester.runAsync(() async {
        // Beaucoup de questions : la page doit rétrécir, pas déborder.
        for (var i = 0; i < 8; i++) {
          s.questions.create(
            PediatricQuestion(
              s.questions.newMeta(),
              childId: 'lou',
              text:
                  'Question $i, assez longue pour tenir sur deux lignes '
                  'dans la colonne de la fiche du médecin ?',
              category: QuestionCategory.autre,
            ),
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final kids = await s.children.watchItems().first;
        return loadFiche(s, kids.firstWhere((k) => k.id == 'lou'));
      });
      expect(d!.questions.length, 12);
      expect(d.treatments, hasLength(2));
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: Center(
              child: RepaintBoundary(key: key, child: FichePage(d)),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('et 3 autres dans l’application'), findsOneWidget);
      expect(find.text('Aucune allergie notée'), findsOneWidget);
      await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pdf = await fichePdf(await box.toImage(pixelRatio: 2));
        expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
        final out = Platform.environment['FICHE_OUT'];
        if (out != null) File('$out/${look.name}.pdf').writeAsBytesSync(pdf);
      });
    });
  }
}
