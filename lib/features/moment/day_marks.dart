import '../../app/session.dart';
import '../../app/style.dart';
import '../../core/models/journal.dart';
import '../../core/models/transmission.dart';
import '../journal/journal_card.dart';

/// Les trois lignes de la frise de la journée.
enum MarkRow { dodo, repas, change }

extension MarkRowInfo on MarkRow {
  String get label => switch (this) {
    MarkRow.dodo => 'Dodo',
    MarkRow.repas => 'Repas',
    MarkRow.change => 'Changes',
  };
  KGlyph get glyph => switch (this) {
    MarkRow.dodo => KGlyph.moon,
    MarkRow.repas => KGlyph.bottle,
    MarkRow.change => KGlyph.diaper,
  };
}

/// Un repère de la frise : un moment, ou une durée quand [end] est connu.
class DayMark {
  const DayMark(
    this.row,
    this.start,
    this.label, {
    this.end,
    this.running = false,
    this.by,
    this.note = false,
  });
  final MarkRow row;
  final DateTime start;
  final DateTime? end;
  final String label;

  /// Dodo ou tétée toujours en cours.
  final bool running;

  /// Qui l'a transmis (nounou, mamie), sinon null.
  final String? by;

  /// Mot reçu : l'heure est celle du message, pas forcément du repas.
  final bool note;

  String get when => running
      ? 'depuis ${frTime(start)}'
      : note
      ? 'noté à ${frTime(start)}'
      : end == null
      ? frTime(start)
      : '${frTime(start)} à ${frTime(end!)}';
}

DateTime dayStart(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime dayAfter(DateTime d) => DateTime(d.year, d.month, d.day + 1);

bool isMeal(JournalEntry e) =>
    e is BottleFeed || e is FeedingSession || e is SolidMeal;

/// Tout ce qui a été noté le jour [day] pour cet enfant, dans l'ordre. Un dodo
/// à cheval sur minuit apparaît dans les deux journées, coupé à minuit.
List<DayMark> dayMarks({
  required Iterable<JournalEntry> entries,
  Iterable<Transmission> transmissions = const [],
  required String childId,
  required DateTime day,
  required DateTime now,
}) {
  final from = dayStart(day), to = dayAfter(day);
  bool inDay(DateTime d) =>
      !d.isBefore(from) && d.isBefore(to) && !d.isAfter(now);
  final out = <DayMark>[];
  for (final e in entries) {
    if (e.childId != childId) continue;
    if (e is SleepSession) {
      final running = e.endedAt == null;
      var end = e.endedAt ?? now;
      if (end.isAfter(now)) end = now;
      if (!end.isAfter(from) || !e.startedAt.isBefore(to)) continue;
      if (!end.isAfter(e.startedAt)) continue;
      out.add(
        DayMark(
          MarkRow.dodo,
          e.startedAt.isBefore(from) ? from : e.startedAt,
          JournalCard.describe(e, now),
          end: end.isAfter(to) ? to : end,
          running: running && !end.isAfter(to),
        ),
      );
    } else if ((isMeal(e) || e is DiaperChange) && inDay(e.startedAt)) {
      out.add(
        DayMark(
          e is DiaperChange ? MarkRow.change : MarkRow.repas,
          e.startedAt,
          JournalCard.describe(e, now),
          running: e is FeedingSession && e.endedAt == null,
        ),
      );
    }
  }
  for (final t in transmissions) {
    final at = t.meta.createdAt;
    if (t.childId != childId || !inDay(at)) continue;
    final row = switch (t.kind) {
      TransmissionKind.repas => MarkRow.repas,
      TransmissionKind.sieste => MarkRow.dodo,
      TransmissionKind.change => MarkRow.change,
      _ => null,
    };
    if (row == null) continue;
    out.add(DayMark(row, at, t.text, by: t.byName, note: true));
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

/// Temps de dodo entre [from] et [to], sans compter deux fois deux dodos qui
/// se chevauchent.
Duration sleepBetween(
  Iterable<JournalEntry> entries,
  String childId,
  DateTime from,
  DateTime to,
  DateTime now,
) {
  final spans = <(DateTime, DateTime)>[];
  for (final e in entries.whereType<SleepSession>()) {
    if (e.childId != childId) continue;
    var a = e.startedAt, b = e.endedAt ?? now;
    if (b.isAfter(now)) b = now;
    if (a.isBefore(from)) a = from;
    if (b.isAfter(to)) b = to;
    if (b.isAfter(a)) spans.add((a, b));
  }
  spans.sort((x, y) => x.$1.compareTo(y.$1));
  var total = Duration.zero;
  DateTime? done;
  for (final (a, b) in spans) {
    final start = done != null && done.isAfter(a) ? done : a;
    if (b.isAfter(start)) {
      total += b.difference(start);
      done = b;
    }
  }
  return total;
}

String plural(int n, String word) => '$n $word${n > 1 ? 's' : ''}';

/// Ce que Koko dit de la journée : des faits notés, jamais un avis.
String dayRemark(List<DayMark> marks, Duration sleep, {required bool today}) {
  if (marks.isEmpty) {
    return today ? 'Rien de noté aujourd’hui.' : 'Rien de noté ce jour-là.';
  }
  if (today) {
    final meal = marks.where((m) => m.row == MarkRow.repas).lastOrNull;
    final nap = marks.where((m) => m.row == MarkRow.dodo).lastOrNull;
    return [
      if (meal != null) 'Dernier repas : ${meal.when}.',
      if (nap != null)
        nap.running
            ? 'Dodo en cours ${nap.when}.'
            : 'Dernier dodo : ${nap.when}.',
      if (meal == null && nap == null) 'Dernier change : ${marks.last.when}.',
    ].join(' ');
  }
  // Les mots de la nounou ne sont pas comptés : ils peuvent doubler une note.
  int n(MarkRow r) => marks.where((m) => m.row == r && !m.note).length;
  return 'Ce jour-là : ${['${n(MarkRow.repas)} repas', if (sleep > Duration.zero) '${JournalCard.ago(sleep)} de dodo', plural(n(MarkRow.change), 'change')].join(', ')} notés.';
}
