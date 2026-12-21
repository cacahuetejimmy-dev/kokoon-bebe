import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/auth_gate.dart';
import 'package:kokoon_bebe/core/data/auth_gateway.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'compte → famille + enfant → code d’invitation → l’autre parent rejoint',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final db = FakeFirebaseFirestore();
      final auth = MemoryAuthGateway();
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      await tester.pumpWidget(
        AuthGate(auth: auth, firestore: db, prefs: prefs),
      );
      await tester.pumpAndSettle();

      // Création du compte.
      expect(find.text('Kokoon Bébé'), findsOneWidget);
      await tester.tap(find.text('Créer un compte'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'elodie@exemple.fr');
      await tester.enterText(find.byType(TextField).at(1), 'motdepasse');
      await tester.tap(find.text('Créer mon compte'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();

      // Création de la famille.
      expect(find.text('Créer la famille'), findsWidgets);
      await tester.enterText(find.byType(TextField).at(0), 'Elodie');
      await tester.enterText(find.byType(TextField).at(1), 'Lou');
      await tester.tap(find.text('Date de naissance'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Garçon'));
      await tester.tap(find.widgetWithText(FilledButton, 'Créer la famille'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      // L'app s'ouvre sur l'accueil de Lou.
      expect(find.text('Lou'), findsWidgets);
      expect(find.text('Consulter'), findsOneWidget);

      // Invitation de l'autre parent.
      await tester.tap(find.byTooltip('Famille et invitations'));
      await tester.pumpAndSettle();
      expect(find.text('Elodie (vous)'), findsOneWidget);
      await tester.tap(find.text('Inviter l’autre parent'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      final codeText = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .firstWhere((t) => RegExp(r'^[A-Z0-9]{3} [A-Z0-9]{3}$').hasMatch(t));

      // Déconnexion, puis le second parent crée son compte et rejoint.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Se déconnecter'), 200);
      await tester.tap(find.text('Se déconnecter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer un compte'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'papa@exemple.fr');
      await tester.enterText(find.byType(TextField).at(1), 'motdepasse2');
      await tester.tap(find.text('Créer mon compte'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      await tester.tap(find.text('J’ai un code'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Alex');
      await tester.tap(find.text('Papa'));
      await tester.enterText(find.byType(TextField).at(1), codeText);
      await tester.tap(find.text('Rejoindre la famille'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lou'), findsWidgets);
      expect(find.text('Consulter'), findsOneWidget);
    },
  );
}
