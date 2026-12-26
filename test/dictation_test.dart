import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/core/ai/dictation.dart';
import 'package:kokoon_bebe/core/models/journal.dart';
import 'package:kokoon_bebe/core/models/pediatric.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/journal/dictation_save.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  final now = DateTime(2026, 12, 24, 10);
  Dictation read(List<Map<String, dynamic>> items) =>
      readDictation({'heard': 'x', 'items': items}, now);

  group('lecture de la dictée', () {
    test('de 21 h à 6 h, dit le matin : la nuit dernière', () {
      final i = read([
        {'kind': 'sleep', 'time': '21:00', 'endTime': '06:00'},
      ]).items.single;
      expect(i.start, DateTime(2026, 12, 23, 21));
      expect(i.end, DateTime(2026, 12, 24, 6));
      expect(i.toCheck, isFalse);
    });

    test('« elle a dormi 2 h » : fin maintenant, à vérifier', () {
      final i = read([
        {'kind': 'sleep', 'minutes': 120},
      ]).items.single;
      expect(i.start, DateTime(2026, 12, 24, 8));
      expect(i.end, now);
      expect(i.toCheck, isTrue);
    });

    test('jamais dans le futur, valeurs impossibles écartées', () {
      final d = read([
        {'kind': 'bottle', 'time': '14:00', 'ml': 1200},
        {'kind': 'temperature', 'celsius': 385},
        {'kind': 'inconnu'},
        {'kind': 'note', 'text': ' '},
        {'kind': 'sleep', 'time': '09:00', 'minutes': 300},
      ]);
      expect(d.items, hasLength(2));
      expect(d.items.first.ml, isNull);
      expect(d.items.first.toCheck, isTrue);
      expect(d.items.last.end, now);
      for (final i in d.items) {
        expect(i.start.isAfter(now), isFalse);
      }
    });

    test('un médicament ne s’enregistre jamais par la dictée', () {
      final i = read([
        {'kind': 'medication', 'text': 'Doliprane', 'time': '09:00'},
      ]).items.single;
      expect(i.canSave, isFalse);
    });

    test('une réponse mal formée ne casse rien', () {
      expect(readDictation(const {}, now).items, isEmpty);
      expect(
        readDictation({
          'items': [1, 'a', null],
        }, now).items,
        isEmpty,
      );
    });
  });

  testWidgets('enregistrement : réveil, dodo déjà en cours', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      final s = await createDemoSession(clock: morningClock());
      final t = s.clock();
      final open = SleepSession(
        s.journal.newMeta(id: 'dodo'),
        childId: 'lou',
        startedAt: t.subtract(const Duration(hours: 1)),
      );
      s.journal.create(open);
      Future<List<JournalEntry>> all() => s.journal.watchItems().first;
      DictatedItem item(DictatedKind k, int ago) => DictatedItem(
        kind: k,
        start: t.subtract(Duration(minutes: ago)),
      );

      final twice = saveDictation(
        s,
        childId: 'lou',
        items: [item(DictatedKind.sleep, 30)],
        existing: await all(),
      );
      expect(twice.journal, 0);
      expect(twice.skipped, 1);

      saveDictation(
        s,
        childId: 'lou',
        items: [item(DictatedKind.wake, 10)],
        existing: await all(),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final slept = (await all()).firstWhere((e) => e.id == 'dodo');
      expect(slept.endedAt, isNotNull);
    });
  });

  testWidgets('dicter, retirer une ligne, enregistrer', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: s!));
    await tester.pumpAndSettle();
    final mic = find.text('Dicter à Koko');
    await tester.scrollUntilVisible(
      mic,
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await centerOn(tester, mic);
    await tester.tap(mic);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('J’ai fini'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Biberon 120 ml'), findsOneWidget);
    // Rien n'est écrit avant la validation.
    final before = await tester.runAsync(() => s.journal.watchItems().first);
    await tester.tap(find.byTooltip('Plus').first);
    await tester.pumpAndSettle();
    expect(find.text('Biberon 130 ml'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Enregistrer les 3'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    final after = await tester.runAsync(() => s.journal.watchItems().first);
    expect(after!.length, before!.length + 2);
    expect(after.whereType<BottleFeed>().any((b) => b.drunkMl == 130), isTrue);
    final qs = await tester.runAsync(() => s.questions.watchItems().first);
    expect(
      qs!.any(
        (PediatricQuestion q) => q.text == 'Quand commencer les purées ?',
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 10));
  });
}
