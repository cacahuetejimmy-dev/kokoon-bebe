import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/models/journal.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/features/watch/watch_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('montre : saisies enregistrées une seule fois, état renvoyé', () async {
    final s = await createDemoSession(clock: morningClock());
    final kid = (await s.children.watchItems().first).first.id;
    // Repart d'un journal sans dodo ni tétée en cours.
    for (final e in await s.journal.watchItems().first) {
      await s.journal.softDelete(e).serverAck;
    }
    final now = s.clock();
    int ago(int min) =>
        now.subtract(Duration(minutes: min)).millisecondsSinceEpoch;
    final inbox = jsonEncode([
      // Volontairement dans le désordre : la montre a pu les envoyer en bloc.
      {'id': 'w3', 'kid': kid, 'op': 'sleepEnd', 'at': ago(30)},
      {'id': 'w2', 'kid': kid, 'op': 'sleepStart', 'at': ago(90)},
      {'id': 'w1', 'kid': kid, 'op': 'bottle', 'ml': 150, 'at': ago(100)},
      {
        'id': 'w4',
        'kid': kid,
        'op': 'diaper',
        'pee': true,
        'stool': false,
        'at': ago(25),
      },
      {'id': 'w5', 'kid': kid, 'op': 'breast', 'side': 'left', 'at': ago(20)},
      {'id': 'w6', 'kid': kid, 'op': 'breast', 'side': 'right', 'at': ago(12)},
      {'id': 'w7', 'kid': kid, 'op': 'meal', 'amount': 'Tout', 'at': ago(5)},
    ]);
    final r = await handleWatchInbox(
      s,
      inbox: inbox,
      done: '[]',
      patience: const Duration(milliseconds: 200),
    );
    await Future.wait(r.acks);
    expect(jsonDecode(r.done), hasLength(7));

    var all = await s.journal.watchItems().first;
    expect(all.whereType<BottleFeed>().single.drunkMl, 150);
    final sleep = all.whereType<SleepSession>().single;
    expect(sleep.endedAt!.difference(sleep.startedAt).inMinutes, 60);
    expect(all.whereType<DiaperChange>().single.pee, isTrue);
    final feed = all.whereType<FeedingSession>().single;
    expect(feed.segments.length, 2);
    expect(feed.breastAt(Breast.left, now).inMinutes, 8);
    expect(all.whereType<SolidMeal>().single.amount, 'Tout');

    final k = (r.state['kids'] as List).first as Map;
    expect(k['sleepSince'], isNull);
    expect((k['feed'] as Map)['side'], 'right');
    expect((k['feed'] as Map)['left'], 8 * 60 * 1000);
    expect(k['lastMl'], 150);
    expect(k['lastMeal'], ago(5));
    // L'état doit rester assez petit pour la montre (100 Ko au plus).
    expect(jsonEncode(r.state).length, lessThan(20000));

    // La même saisie reçue deux fois ne crée pas de doublon, même si la
    // liste des saisies faites a été perdue.
    for (final done in [r.done, '[]']) {
      final again = await handleWatchInbox(
        s,
        inbox: inbox,
        done: done,
        patience: const Duration(milliseconds: 200),
      );
      await Future.wait(again.acks);
    }
    all = await s.journal.watchItems().first;
    expect(all, hasLength(5));

    final end = await handleWatchInbox(
      s,
      inbox: jsonEncode([
        {
          'id': 'w8',
          'kid': kid,
          'op': 'breastEnd',
          'at': now.millisecondsSinceEpoch,
        },
      ]),
      done: r.done,
      patience: const Duration(milliseconds: 200),
    );
    await Future.wait(end.acks);
    all = await s.journal.watchItems().first;
    final f = all.whereType<FeedingSession>().single;
    expect(f.endedAt, isNotNull);
    expect(f.segments.every((g) => g.end != null), isTrue);
  });

  test('montre : qui vient me chercher et RDV des jours à venir', () async {
    final s = await createDemoSession(clock: morningClock());
    final r = await handleWatchInbox(
      s,
      inbox: '[]',
      done: '[]',
      patience: const Duration(milliseconds: 200),
    );
    final kids = (r.state['kids'] as List).cast<Map>();
    final now = s.clock().millisecondsSinceEpoch;
    final picks = kids.expand((k) => k['picks'] as List).cast<Map>().toList();
    expect(picks, isNotEmpty);
    expect(picks.every((p) => (p['at'] as int) > now), isTrue);
    expect(picks.every((p) => (p['leave'] as int) < (p['at'] as int)), isTrue);
    final rdvs = kids.expand((k) => k['rdvs'] as List);
    expect(rdvs, isNotEmpty);
  });
}
