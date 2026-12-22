import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/models/entity.dart';
import 'package:kokoon_bebe/core/models/journal.dart';
import 'package:kokoon_bebe/features/journal/journal_digest.dart';

void main() {
  test('synthèse du journal depuis le dernier RDV', () {
    final from = DateTime(2026, 12, 1);
    final to = DateTime(2026, 12, 11);
    var i = 0;
    EntityMeta m() => EntityMeta.create(id: 'e${i++}', by: 'maman', at: from);
    final entries = <JournalEntry>[
      BottleFeed(
        m(),
        childId: 'lou',
        startedAt: DateTime(2026, 12, 2, 8),
        drunkMl: 120,
      ),
      BottleFeed(
        m(),
        childId: 'lou',
        startedAt: DateTime(2026, 12, 2, 12),
        drunkMl: 180,
      ),
      FeedingSession(
        m(),
        childId: 'lou',
        startedAt: DateTime(2026, 12, 3, 9),
        endedAt: DateTime(2026, 12, 3, 9, 20),
        segments: [
          FeedingSegment(
            breast: Breast.left,
            start: DateTime(2026, 12, 3, 9),
            end: DateTime(2026, 12, 3, 9, 12),
          ),
          FeedingSegment(
            breast: Breast.right,
            start: DateTime(2026, 12, 3, 9, 12),
            end: DateTime(2026, 12, 3, 9, 20),
          ),
        ],
      ),
      TemperatureReading(
        m(),
        childId: 'lou',
        startedAt: DateTime(2026, 12, 5, 20),
        celsius: 38.4,
      ),
      DiaperChange(
        m(),
        childId: 'lou',
        startedAt: DateTime(2026, 12, 6, 7),
        pee: true,
        stool: true,
        stoolAspect: StoolAspect.liquide,
      ),
      // Autre enfant et hors période : ignorés.
      BottleFeed(
        m(),
        childId: 'emma',
        startedAt: DateTime(2026, 12, 2),
        drunkMl: 200,
      ),
      BottleFeed(
        m(),
        childId: 'lou',
        startedAt: DateTime(2026, 11, 20),
        drunkMl: 90,
      ),
    ];
    final d = digestJournal(
      entries: entries,
      measures: const [],
      childId: 'lou',
      from: from,
      to: to,
    );
    final text = d.asFacts('Bébé : Lou.');
    expect(d.days, 10);
    expect(text, contains('2 biberons'));
    expect(text, contains('30 ml par jour'));
    expect(text, contains('le plus gros 180 ml'));
    expect(text, contains('1 tétée ('));
    expect(text, contains('gauche 12 min / droit 8 min'));
    expect(text, contains('38,4 °C'));
    expect(text, contains('Selles liquide le 6/12'));
    expect(text, isNot(contains('200')));
  });
}
