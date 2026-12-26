import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  testWidgets(
    'consultation : accord, question posée, compte-rendu à compléter',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final session = await tester.runAsync(
        () => createDemoSession(clock: morningClock()),
      );
      await tester.pumpWidget(KokoonApp(session: session!));
      await tester.pumpAndSettle();

      // Le RDV « rhume » d'il y a 6 jours attend encore des éléments.
      await showOnHome(tester, find.text('Compte-rendu à compléter'));
      expect(find.text('Compte-rendu à compléter'), findsOneWidget);

      // Pas de RDV aujourd'hui : le bouton Consulter propose les prochains.
      await tester.tap(find.text('Consulter'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('Pas de RDV aujourd’hui pour Lou'), findsOneWidget);
      expect(find.text('RDV imprévu'), findsOneWidget);
      // Icône micro de « Démarrer maintenant » (les RDV ont un stéthoscope).
      await tester.tap(find.text('Démarrer maintenant'));
      await tester.pumpAndSettle();

      // Étape 1 : l'accord.
      expect(find.textContaining('ÉTAPE 1 SUR 2'), findsOneWidget);
      await tester.tap(find.text('Oui, on enregistre'));
      await tester.pumpAndSettle();

      // Étape 2 : les questions.
      expect(find.textContaining('ÉTAPE 2 SUR 2'), findsOneWidget);
      expect(find.textContaining('Enregistrement 00:'), findsOneWidget);
      await tester.tap(
        find.text('Il respire bruyamment la nuit, est-ce normal ?'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField),
        'Oui, c’est fréquent à cet âge.',
      );
      await tester.tap(find.text('Question posée'));
      await tester.pumpAndSettle();
      expect(find.text('POSÉES (1)'), findsOneWidget);

      await tester.tap(find.text('Terminer la consultation'));
      await tester.pumpAndSettle();

      // Compte-rendu : mesures vides, à compléter à la roue.
      expect(find.text('Compte-rendu'), findsOneWidget);
      expect(find.text('À compléter'), findsWidgets);
      await tester.tap(find.text('Poids'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Dernière mesure : 6,18 kg'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.add).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer 6,19 kg'));
      await tester.pumpAndSettle();
      expect(find.text('6,19 kg'), findsOneWidget);

      final list = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last;
      await tester.scrollUntilVisible(
        find.text('Oui, c’est fréquent à cet âge.'),
        200,
        scrollable: list,
      );
      // Ordonnance proposée, et un bouton toujours visible pour terminer.
      await tester.scrollUntilVisible(
        find.text('Une ordonnance ?'),
        200,
        scrollable: list,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Valider et terminer le RDV'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(find.text('Compte-rendu'), findsNothing);
      expect(find.textContaining('RDV terminé'), findsOneWidget);
    },
  );

  testWidgets('RDV imprévu : démarré tout de suite avec enregistrement', (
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
    final before = (await tester.runAsync(
      () => session.appointments.watchItems().first,
    ))!.length;

    await tester.tap(find.text('Consulter'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Urgences'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Motif (facultatif)'),
      'Chute du canapé',
    );
    await tester.tap(find.text('Démarrer maintenant'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    expect(find.textContaining('ÉTAPE 1 SUR 2'), findsOneWidget);
    final after = (await tester.runAsync(
      () => session.appointments.watchItems().first,
    ))!;
    expect(after.length, before + 1);
    expect(
      after.where(
        (a) => a.reasonDetail == 'RDV imprévu · Urgences · Chute du canapé',
      ),
      hasLength(1),
    );
  });
}
