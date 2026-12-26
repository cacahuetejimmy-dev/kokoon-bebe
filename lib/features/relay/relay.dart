import '../../core/models/childcare.dart';
import '../../core/models/journal.dart';
import '../../core/models/relay.dart';
import '../../core/models/transmission.dart';
import '../../core/models/treatment.dart';
import '../family_data/family_data.dart';
import '../moment/day_marks.dart';

/// La journée de garde, résumée pour la personne qui récupère l'enfant.
class Relay {
  const Relay({
    required this.childId,
    required this.childName,
    required this.day,
    required this.care,
    required this.since,
    required this.marks,
    required this.sleep,
    required this.words,
    required this.given,
    required this.waiting,
    this.receipt,
  });
  final String childId, childName;
  final DateTime day;
  final CareDay care;

  /// Heure du dépôt : le résumé commence là.
  final DateTime since;
  final List<DayMark> marks;
  final Duration sleep;

  /// Mots reçus, dans l'ordre, y compris repas et siestes racontés.
  final List<Transmission> words;
  final List<ScheduledDose> given;

  /// Prises prévues pendant la garde et pas cochées.
  final List<ScheduledDose> waiting;
  final RelayReceipt? receipt;

  String get id => RelayReceipt.idFor(childId, day);

  /// Mots de la nounou compris : pendant la garde, c'est elle qui raconte.
  int count(MarkRow r) => marks.where((m) => m.row == r).length;

  /// Durée totale, sauf si un dodo n'est connu que par un mot.
  Duration? get sleepTotal =>
      sleep == Duration.zero ||
          marks.any((m) => m.row == MarkRow.dodo && m.note)
      ? null
      : sleep;

  /// Dernier de cette sorte, mots de la nounou compris.
  DayMark? last(MarkRow r) => marks.where((m) => m.row == r).lastOrNull;
  bool get isEmpty =>
      marks.isEmpty && words.isEmpty && given.isEmpty && waiting.isEmpty;
}

/// Le relais est proposé de 45 min avant l'heure de récupération à 3 h après.
/// Rien les jours sans garde, ni si rien n'a été noté depuis le dépôt.
Relay? relayOf({
  required FamilyData data,
  required String childId,
  required Iterable<JournalEntry> entries,
  required Iterable<Transmission> transmissions,
  required Iterable<RelayReceipt> receipts,
}) {
  final now = data.now;
  final child = data.child(childId);
  final care = data.careDay(childId, now);
  final pick = care.pickMinutes;
  if (child == null || !care.away || pick == null) return null;
  final day = dayStart(now);
  DateTime at(int m) => DateTime(now.year, now.month, now.day, 0, m);
  if (now.isBefore(at(pick - 45)) || now.isAfter(at(pick + 180))) return null;
  final since = at(care.dropMinutes ?? 8 * 60);
  final doses = data
      .dosesOn(childId, now)
      .where((d) => !d.due.isBefore(since) && !d.due.isAfter(at(pick)));
  final id = RelayReceipt.idFor(childId, day);
  final relay = Relay(
    childId: childId,
    childName: child.firstName,
    day: day,
    care: care,
    since: since,
    marks: [
      for (final m in dayMarks(
        entries: entries,
        transmissions: transmissions,
        childId: childId,
        day: day,
        now: now,
      ))
        if (!m.start.isBefore(since)) m,
    ],
    sleep: sleepBetween(entries, childId, since, now, now),
    words: [
      for (final t in transmissions)
        if (t.childId == childId &&
            !t.meta.createdAt.isBefore(since) &&
            !t.meta.createdAt.isAfter(now))
          t,
    ]..sort((a, b) => a.meta.createdAt.compareTo(b.meta.createdAt)),
    given: [
      for (final d in doses)
        if (d.done) d,
    ],
    waiting: [
      for (final d in doses)
        if (!d.done && d.due.isBefore(now)) d,
    ],
    receipt: receipts.where((r) => r.id == id).firstOrNull,
  );
  return relay.isEmpty ? null : relay;
}

/// « chez la nounou », « à la crèche »…
String keeperPlace(Giver g) => switch (g) {
  Giver.creche => 'à la crèche',
  Giver.nounou => 'chez la nounou',
  Giver.mamie => 'chez Mamie',
  Giver.parents || Giver.selonGarde => 'à la maison',
};
