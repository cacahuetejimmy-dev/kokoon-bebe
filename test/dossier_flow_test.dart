import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/growth/growth.dart';
import 'package:kokoon_bebe/core/models/child.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  test('OMS : médiane et percentiles', () {
    // Médiane OMS du poids d'une fille à la naissance : 3,23 kg.
    expect(
      whoValue(GrowthMeasure.weight, Sex.fille, 0, 0),
      closeTo(3.23, 0.01),
    );
    expect(whoZ(GrowthMeasure.weight, Sex.fille, 0, 3.2322), closeTo(0, 0.01));
    expect(percentileOf(0), closeTo(50, 0.1));
    expect(percentileOf(1.881), closeTo(97, 0.2));
  });

  testWidgets('dossier : fiche, courbe, ajout d’une mesure et d’un enfant', (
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

    await tester.tap(find.text('Dossier'));
    await tester.pumpAndSettle();
    expect(find.text('Dossier de Lou'), findsOneWidget);
    expect(find.text('Garçon'), findsOneWidget);

    await tester.ensureVisible(find.text('Croissance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Croissance'));
    await tester.pumpAndSettle();
    expect(find.textContaining('6,18 kg'), findsWidgets);
    expect(find.textContaining('e percentile'), findsWidgets);

    await tester.tap(find.text('Ajouter une mesure'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Enregistrer 6,19'));
    await tester.pumpAndSettle();
    final m = await tester.runAsync(() => session.measures.watchItems().first);
    expect(m!.length, 4);

    // Erreur de saisie : la mesure se retire de la courbe.
    final list = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last;
    await tester.scrollUntilVisible(
      find.text('6,19 kg'),
      200,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('6,19 kg').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer de la courbe (erreur de saisie)'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    final m2 = await tester.runAsync(() => session.measures.watchItems().first);
    expect(m2!.length, 3);
    await tester.scrollUntilVisible(
      find.text('Vaccins'),
      -300,
      scrollable: list,
    );

    await tester.ensureVisible(find.text('Vaccins'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vaccins'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 mois'), findsWidgets);
    await tester.tap(find.byTooltip('Marquer comme fait').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final v = await tester.runAsync(
      () => session.vaccinations.watchItems().first,
    );
    expect(v!.single.name, 'Hexavalent (DTCaP-Hib-HepB)');
    // Coche verte, et la date se corrige.
    await tester.tap(find.byTooltip('Modifier').first);
    await tester.pumpAndSettle();
    expect(find.text('Modifier le vaccin'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'AB123');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final v2 = await tester.runAsync(
      () => session.vaccinations.watchItems().first,
    );
    expect(v2!.single.lot, 'AB123');

    await tester.tap(find.text('Ajouter un enfant'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Noé');
    expect(find.text('Date de naissance'), findsOneWidget);
  });
}
