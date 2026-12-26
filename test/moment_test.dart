import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/models/childcare.dart';
import 'package:kokoon_bebe/core/models/entity.dart';
import 'package:kokoon_bebe/core/models/journal.dart';
import 'package:kokoon_bebe/core/models/pediatric.dart';
import 'package:kokoon_bebe/core/models/transmission.dart';
import 'package:kokoon_bebe/core/models/treatment.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/moment/day_marks.dart';
import 'package:kokoon_bebe/features/moment/day_view.dart';
import 'package:kokoon_bebe/features/moment/moment.dart';
import 'package:kokoon_bebe/features/moment/moment_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

// Mardi 29 décembre 2026 : crèche, Papa dépose, Maman récupère.
DateTime at(int h, [int m = 0, int d = 29]) => DateTime(2026, 12, d, h, m);
EntityMeta meta(String id, DateTime t) =>
    EntityMeta.create(id: id, by: 'maman', at: t);
SleepSession nap(String id, DateTime a, DateTime? b) =>
    SleepSession(meta(id, a), childId: 'lou', startedAt: a, endedAt: b);
BottleFeed bottle(String id, DateTime a, [String child = 'lou']) =>
    BottleFeed(meta(id, a), childId: child, startedAt: a, drunkMl: 120);

void main() {
  test('le moment suit l’heure, un RDV du jour passe devant', () {
    expect(homeMoment(at(5, 59)), HomeMoment.nuit);
    expect(homeMoment(at(6)), HomeMoment.matin);
    expect(homeMoment(at(10)), HomeMoment.journee);
    expect(homeMoment(at(17)), HomeMoment.soir);
    expect(homeMoment(at(21, 30)), HomeMoment.nuit);
    Appointment rdv(DateTime t) =>
        Appointment(meta('r', t), childId: 'lou', scheduledAt: t);
    expect(homeMoment(at(8), rdv: rdv(at(16))), HomeMoment.rdv);
    expect(homeMoment(at(3), rdv: rdv(at(16))), HomeMoment.nuit);
    expect(homeMoment(at(5), rdv: rdv(at(7))), HomeMoment.rdv);
  });

  test('compte à rebours du RDV', () {
    expect(countdown(at(10, 30), at(9, 30)), 'dans 1 h');
    expect(countdown(at(10, 30), at(10)), 'dans 30 min');
    expect(countdown(at(10, 30), at(10, 31)), 'c’est l’heure');
  });

  test('garde : dépôt le matin, retour ensuite, rien après', () {
    const d = CareDay(
      keeper: Giver.creche,
      dropBy: 'Papa',
      dropMinutes: 510,
      pickBy: 'Maman',
      pickMinutes: 1050,
    );
    expect(careLine(d, 40, at(8), now: at(8))!.title, 'Papa dépose à 8h30');
    final back = careLine(d, 40, at(12), now: at(12))!;
    expect(back.title, 'Maman récupère à 17h30');
    expect(back.sub, contains('16h50'));
    expect(careLine(d, 40, at(18), now: at(18)), isNull);
  });

  test('un dodo à cheval sur minuit est coupé entre les deux jours', () {
    final all = [nap('n', at(21, 0, 28), at(6, 30))];
    final hier = dayMarks(
      entries: all,
      childId: 'lou',
      day: at(0, 0, 28),
      now: at(12),
    );
    final auj = dayMarks(entries: all, childId: 'lou', day: at(0), now: at(12));
    expect(hier.single.end, at(0));
    expect(hier.single.running, isFalse);
    expect(auj.single.start, at(0));
    expect(auj.single.end, at(6, 30));
  });

  test('rien du futur, ni d’un autre enfant ; mots de la nounou repérés', () {
    final marks = dayMarks(
      entries: [
        bottle('a', at(7)),
        bottle('b', at(15)),
        bottle('c', at(8), 'emma'),
        nap('d', at(11), null),
      ],
      transmissions: [
        Transmission(
          meta('t', at(9)),
          childId: 'lou',
          kind: TransmissionKind.repas,
          text: 'A tout fini',
          byName: 'Sarah',
        ),
      ],
      childId: 'lou',
      day: at(0),
      now: at(12),
    );
    expect(marks.map((m) => m.start), [at(7), at(9), at(11)]);
    expect(marks[1].by, 'Sarah');
    expect(marks[1].when, 'noté à 9h00');
    expect(marks[2].running, isTrue);
    expect(
      dayRemark(marks, Duration.zero, today: true),
      'Dernier repas : noté à 9h00. Dodo en cours depuis 11h00.',
    );
  });

  test('deux dodos qui se chevauchent ne comptent qu’une fois', () {
    expect(
      sleepBetween(
        [nap('a', at(9), at(11)), nap('b', at(10), at(12))],
        'lou',
        at(0),
        at(24),
        at(20),
      ),
      const Duration(hours: 3),
    );
  });

  for (final look in [HomeLook.carte, HomeLook.ciel]) {
    testWidgets('frise ${look.name} : glisser montre hier', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 850);
      addTearDown(tester.view.reset);
      homeLook = look;
      addTearDown(() => homeLook = HomeLook.carte);
      final session = await tester.runAsync(
        () => createDemoSession(clock: () => at(15, 20)),
      );
      await tester.pumpWidget(KokoonApp(session: session!));
      await tester.pumpAndSettle();
      final frise = find.byType(DayView);
      await showOnHome(tester, frise);
      // Lentement, sans élan.
      await tester.timedDrag(
        frise,
        const Offset(120, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hier'), findsOneWidget);
      expect(find.textContaining('Ce jour-là : 6 repas'), findsOneWidget);
      await tester.drag(frise, const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(find.text('Hier'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final look in HomeLook.values) {
    for (final (name, h, m, expected) in [
      ('matin', 7, 20, 'Papa dépose à 8h30'),
      ('journée', 15, 20, 'Maman récupère à 17h30'),
      ('soir', 18, 15, 'Demain : Maman dépose à 8h30'),
      ('nuit', 23, 50, 'Dernier repas il y a 3 h 10'),
      ('rdv', 9, 30, 'RDV dans 1 h'),
    ]) {
      for (final (w, tall) in [(360.0, 740.0), (740.0, 360.0)]) {
        testWidgets('accueil ${look.name}, $name, $w', (tester) async {
          SharedPreferences.setMockInitialValues({});
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(w, tall);
          addTearDown(tester.view.reset);
          homeLook = look;
          addTearDown(() => homeLook = HomeLook.carte);
          final session = await tester.runAsync(
            () => createDemoSession(
              clock: () => at(h, m),
              rdvToday: name == 'rdv',
            ),
          );
          await tester.pumpWidget(KokoonApp(session: session!));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.textContaining(expected, skipOffstage: false),
            findsWidgets,
          );
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  }
}
