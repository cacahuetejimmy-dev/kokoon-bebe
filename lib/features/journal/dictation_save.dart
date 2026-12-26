import '../../app/session.dart';
import '../../core/ai/dictation.dart';
import '../../core/models/journal.dart';
import '../../core/models/pediatric.dart';

/// Ce qui a été enregistré : lignes du journal et questions.
typedef DictationSaved = ({int journal, int questions, int skipped});

/// Enregistre les lignes vérifiées par le parent.
/// Un dodo déjà en cours n'est pas créé deux fois ; un réveil le termine.
DictationSaved saveDictation(
  AppSession s, {
  required String childId,
  required List<DictatedItem> items,
  required List<JournalEntry> existing,
}) {
  var journal = 0, questions = 0, skipped = 0;
  var open = existing
      .whereType<SleepSession>()
      .where((e) => e.childId == childId && e.endedAt == null)
      .firstOrNull;
  // Dans l'ordre des heures : « elle a dormi, puis s'est réveillée ».
  final sorted = [...items]..sort((a, b) => a.start.compareTo(b.start));
  void create(JournalEntry e) {
    s.journal.create(e);
    journal++;
  }

  for (final i in sorted) {
    if (!i.canSave) {
      skipped++;
      continue;
    }
    switch (i.kind) {
      case DictatedKind.bottle:
        create(
          BottleFeed(
            s.journal.newMeta(),
            childId: childId,
            startedAt: i.start,
            drunkMl: i.ml,
            comment: i.text,
          ),
        );
      case DictatedKind.breast:
        final mid = i.start.add(Duration(minutes: i.leftMin));
        create(
          FeedingSession(
            s.journal.newMeta(),
            childId: childId,
            startedAt: i.start,
            endedAt: i.end ?? i.start,
            segments: [
              if (i.leftMin > 0)
                FeedingSegment(breast: Breast.left, start: i.start, end: mid),
              if (i.rightMin > 0)
                FeedingSegment(
                  breast: Breast.right,
                  start: mid,
                  end: mid.add(Duration(minutes: i.rightMin)),
                ),
            ],
            comment: i.leftMin + i.rightMin == 0 && i.minutes > 0
                ? [?i.text, '${i.minutes} min'].join(' · ')
                : i.text,
          ),
        );
      case DictatedKind.meal:
        create(
          SolidMeal(
            s.journal.newMeta(),
            childId: childId,
            startedAt: i.start,
            food: i.text ?? 'Repas',
            amount: i.amount,
          ),
        );
      case DictatedKind.sleep:
        if (i.end == null && open != null) {
          skipped++;
          continue;
        }
        final e = SleepSession(
          s.journal.newMeta(),
          childId: childId,
          startedAt: i.start,
          endedAt: i.end,
          comment: i.text,
        );
        create(e);
        if (i.end == null) open = e;
      case DictatedKind.wake:
        if (open != null && open.startedAt.isBefore(i.start)) {
          s.journal.update(open, {'endedAt': i.start});
          open = null;
          journal++;
        } else {
          create(
            JournalNote(
              s.journal.newMeta(),
              childId: childId,
              startedAt: i.start,
              comment: 'Réveil',
            ),
          );
        }
      case DictatedKind.diaper:
        create(
          DiaperChange(
            s.journal.newMeta(),
            childId: childId,
            startedAt: i.start,
            pee: i.pee,
            stool: i.stool,
            stoolAspect: i.aspect,
            comment: i.text,
          ),
        );
      case DictatedKind.temperature:
        create(
          TemperatureReading(
            s.journal.newMeta(),
            childId: childId,
            startedAt: i.start,
            celsius: i.celsius!,
          ),
        );
      case DictatedKind.note:
        create(
          JournalNote(
            s.journal.newMeta(),
            childId: childId,
            startedAt: i.start,
            comment: i.text,
          ),
        );
      case DictatedKind.question:
        s.questions.create(
          PediatricQuestion(
            s.questions.newMeta(),
            childId: childId,
            text: i.text!,
          ),
        );
        questions++;
      case DictatedKind.medication:
        skipped++;
    }
  }
  return (journal: journal, questions: questions, skipped: skipped);
}
