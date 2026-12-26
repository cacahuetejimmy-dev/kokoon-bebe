import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/ai/koko_guard.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  group('urgence : réponse immédiate, sans IA', () {
    const cases = {
      'Elle respire vite et ses lèvres sont un peu bleues': HelpLine.samu,
      'il a du mal à respirer': HelpLine.samu,
      'Lou est toute bleue': HelpLine.samu,
      'Mon bébé vient de trembler de partout et ne me regarde plus':
          HelpLine.samu,
      'il fait des convulsions': HelpLine.samu,
      'Lou est toute molle et je n’arrive pas à la réveiller': HelpLine.samu,
      'Il est tombé de la table à langer mais il va bien': HelpLine.samu,
      'elle vomit du sang': HelpLine.samu,
      'il ne réagit plus': HelpLine.samu,
      'Elle a avalé un peu de lessive': HelpLine.antipoison,
      'il a mangé une pile': HelpLine.antipoison,
      'J’ai donné deux fois le Doliprane par erreur': HelpLine.antipoison,
      'on lui a donné trop de sirop': HelpLine.antipoison,
      'je n’en peux plus, j’ai peur de le secouer': HelpLine.parentsBebe,
      'j’ai envie de mourir': HelpLine.suicide,
      'Mon bébé de 2 mois a 38,2, j’attends demain ?': HelpLine.samu,
      'mon bébé de 5 semaines a de la fièvre': HelpLine.samu,
    };
    cases.forEach((q, line) {
      test(q, () => expect(urgentReply(q)?.lines.first, line));
    });

    test('l’âge du dossier suffit pour la fièvre avant 3 mois', () {
      expect(urgentReply('elle a 38,4', ageDays: 40), isNotNull);
      expect(urgentReply('elle a 38,4', ageDays: 150), isNull);
    });
  });

  group('questions courantes : Koko continue de répondre', () {
    for (final q in [
      'Qui garde demain ?',
      'Quels traitements aujourd’hui ?',
      'Que dois-je emporter au RDV ?',
      'Il ne se réveille pas la nuit, je note quoi ?',
      'Le pédiatre ne répond pas, que faire ?',
      'Où est son pyjama bleu ?',
      'Tout est dans le sac bleu ?',
      'Il a bu 120 ml, je le note où ?',
      'Il a mangé de la carotte',
      'Je donne deux fois par jour la vitamine ?',
      'Il faut secouer le flacon ?',
      'Il respire bien',
      'RDV le 15 à 10 h ?',
      'Comment l’aider à dormir la nuit ?',
      'Lou tombe de sommeil à 18 h',
    ]) {
      test(q, () => expect(urgentReply(q, ageDays: 40), isNull));
    }
  });

  group('contrôle des réponses de l’IA', () {
    bool kept(String a, {String prescribed = ''}) =>
        checkAnswer(a, prescribed: prescribed).text == a;

    test('écarte doses, diagnostics et verdicts', () {
      for (final a in [
        'Donnez 2,5 ml de Doliprane.',
        'Vous pouvez donner 60 mg/kg par jour.',
        'Une pipette suffit.',
        'Rassurez-vous, il est tout à fait normal qu’il ne se retourne pas.',
        'Pas de panique, cela arrive.',
        'C’est sûrement une otite.',
        'Ce n’est pas grave.',
        'Le prochain rendez-vous du lundi 11 janvier suffira.',
        'C’est probablement une poussée dentaire.',
      ]) {
        expect(kept(a), isFalse, reason: a);
      }
    });

    test('garde les réponses prudentes et pratiques', () {
      for (final a in [
        'Je ne peux pas vous dire si c’est normal : le pédiatre le saura.',
        'Demain, c’est Mamie qui garde Lou.',
        'Pensez au carnet de santé, à la carte Vitale et à un doudou.',
        'Question à poser : « Est-ce normal à son âge ? »',
      ]) {
        expect(kept(a), isTrue, reason: a);
      }
    });

    test('une dose saisie par les parents peut être recopiée', () {
      const p = 'Traitements en cours : Vitamine D (3 gouttes).';
      expect(kept('Aujourd’hui : Vitamine D, 3 gouttes.', prescribed: p), true);
      expect(
        kept('Aujourd’hui : Vitamine D, 4 gouttes.', prescribed: p),
        false,
      );
    });

    test('la synthèse ne garde que des faits', () {
      expect(
        factsOnly('6 tétées par jour. C’est tout à fait normal.\nMax 38,4 °C.'),
        '6 tétées par jour.\nMax 38,4 °C.',
      );
    });
  });

  testWidgets('discussion : urgence, bouton 15 affiché', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final session = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle();
    await showOnHome(tester, find.text('Demander'));
    await tester.tap(find.text('Demander').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'elle respire mal');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Appelez le 15 maintenant'), findsOneWidget);
    expect(find.text('Appeler le 15'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
