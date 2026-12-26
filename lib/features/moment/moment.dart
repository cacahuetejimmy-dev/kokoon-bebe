import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/style.dart';
import '../../core/models/childcare.dart';
import '../../core/models/family.dart';
import '../../core/models/journal.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/care_tab.dart';
import '../family_data/family_data.dart';
import '../journal/journal_card.dart';
import '../relay/relay.dart';
import 'day_marks.dart';

/// L'accueil se réorganise selon le moment de la journée.
enum HomeMoment { matin, journee, rdv, soir, nuit }

extension HomeMomentInfo on HomeMoment {
  String get title => switch (this) {
    HomeMoment.matin => 'Ce matin',
    HomeMoment.journee => 'Aujourd’hui',
    HomeMoment.rdv => 'Jour de RDV',
    HomeMoment.soir => 'Ce soir',
    HomeMoment.nuit => 'Cette nuit',
  };
  KGlyph get glyph => switch (this) {
    HomeMoment.matin || HomeMoment.journee => KGlyph.sun,
    HomeMoment.rdv => KGlyph.note,
    HomeMoment.soir || HomeMoment.nuit => KGlyph.moon,
  };
}

/// Le RDV du jour, tant qu'il n'est pas passé depuis plus d'une heure.
Appointment? todaysAppointment(PediatricOverview o, DateTime now) => o.upcoming
    .where(
      (a) =>
          dayStart(a.scheduledAt) == dayStart(now) &&
          now.isBefore(a.scheduledAt.add(const Duration(hours: 1))),
    )
    .firstOrNull;

/// Nuit de 21 h 30 à 6 h, matin jusqu'à 10 h, soir à partir de 17 h. Un RDV
/// dans la journée passe devant, dès 6 h.
HomeMoment homeMoment(DateTime now, {Appointment? rdv}) {
  final m = now.hour * 60 + now.minute;
  final near =
      rdv != null && rdv.scheduledAt.difference(now) < const Duration(hours: 3);
  if (rdv != null && (near || (m >= 6 * 60 && m < 21 * 60 + 30))) {
    return HomeMoment.rdv;
  }
  if (m < 6 * 60 || m >= 21 * 60 + 30) return HomeMoment.nuit;
  if (m < 10 * 60) return HomeMoment.matin;
  return m < 17 * 60 ? HomeMoment.journee : HomeMoment.soir;
}

/// « dans 45 min », « dans 1 h 10 », « c'est l'heure ».
String countdown(DateTime at, DateTime now) {
  final m = (at.difference(now).inSeconds / 60).ceil();
  return m <= 0
      ? 'c’est l’heure'
      : 'dans ${JournalCard.ago(Duration(minutes: m)).replaceFirst(' h 00', ' h')}';
}

/// Une ligne utile maintenant : un fait, une prise à cocher ou une affaire à
/// préparer.
class MomentLine {
  const MomentLine(
    this.title, {
    this.sub = '',
    this.glyph,
    this.icon,
    this.dose,
    this.prepKey,
    this.checked,
    this.late = false,
    this.toTreatments = false,
    this.at,
    this.topic,
  });
  final String title;
  final String sub;
  final KGlyph? glyph;
  final IconData? icon;

  /// Prise de traitement, à cocher sur place.
  final ScheduledDose? dose;

  /// Affaire à préparer avant un RDV avec vaccin.
  final String? prepKey;
  final bool? checked;
  final bool late;

  /// Un toucher ouvre les traitements.
  final bool toTreatments;

  /// Heure prévue, pour ranger la ligne dans le fil de la journée.
  final DateTime? at;

  /// Sujet dont Koko parle quand on le pose dessus.
  final String? topic;
}

/// Garde : qui dépose avant l'heure du dépôt, qui récupère ensuite.
MomentLine? careLine(CareDay d, int reminder, DateTime day, {DateTime? now}) {
  DateTime at(int m) => DateTime(day.year, day.month, day.day, 0, m);
  if (!d.away) {
    return const MomentLine(
      'À la maison',
      icon: Icons.home_outlined,
      topic: 'garde',
    );
  }
  if (now != null && !careCardVisible(d, now)) return null;
  final drop = d.dropMinutes, pick = d.pickMinutes;
  final by = FamilyWords.whoOrNull(d.dropBy);
  final back = FamilyWords.whoOrNull(d.pickBy);
  final leaves = pick == null
      ? null
      : '${back == null ? 'Retour' : '$back récupère'} à ${hm(pick)}';
  if (drop != null &&
      (now == null || now.isBefore(at(drop + 30)) || pick == null)) {
    return MomentLine(
      '${by == null ? 'Dépôt' : '$by dépose'} à ${hm(drop)}',
      sub: [d.keeper.label, ?leaves].join(' · '),
      icon: Icons.child_friendly_outlined,
      at: at(drop),
      topic: 'garde',
    );
  }
  if (leaves == null) {
    return MomentLine(
      d.keeper.label,
      icon: Icons.child_friendly_outlined,
      topic: 'garde',
    );
  }
  return MomentLine(
    leaves,
    sub: '${d.keeper.label} · partir à ${hm(leaveAt(d, reminder))}',
    icon: Icons.child_friendly_outlined,
    at: at(pick!),
    topic: 'garde',
  );
}

MomentLine doseLine(ScheduledDose d, DateTime now) {
  final late = !d.done && now.isAfter(d.due.add(const Duration(minutes: 30)));
  return MomentLine(
    '${d.treatment.medication} · ${d.treatment.dose}',
    sub: '${d.plan.time} · ${d.giver.label}${late ? ' · en retard' : ''}',
    glyph: KGlyph.pill,
    dose: d,
    checked: d.done,
    late: late,
    at: d.due,
    topic: 'traitements',
  );
}

/// Ce qui sert à ce moment-là, le plus pressé d'abord.
List<MomentLine> momentLines({
  required HomeMoment moment,
  required String childId,
  required FamilyData data,
  required PediatricOverview overview,
  required Iterable<JournalEntry> entries,
  Appointment? rdv,
  List<(String, String, String)> prep = const [],
  String? escort,
  Relay? relay,
}) {
  final now = data.now;
  final reminder = data.planOf(childId)?.leaveReminderMinutes ?? 40;
  final care = careLine(data.careDay(childId, now), reminder, now, now: now);
  final waiting = data.dosesOn(childId, now).where((d) => !d.done).toList();
  // Les prises du moment, sinon la prochaine. Une prise oubliée depuis
  // longtemps n'est pas proposée d'un toucher : elle est signalée à part.
  final old = now.subtract(const Duration(hours: 3));
  final missed = waiting.where((d) => d.due.isBefore(old)).length;
  final due = waiting
      .where(
        (d) =>
            !d.due.isBefore(old) &&
            d.due.isBefore(now.add(const Duration(hours: 1))),
      )
      .toList();
  final doses = [
    for (final d
        in due.isEmpty
            ? waiting.where((d) => d.due.isAfter(now)).take(1)
            : due.take(2))
      doseLine(d, now),
    if (missed > 0)
      MomentLine(
        missed == 1 ? '1 prise non cochée' : '$missed prises non cochées',
        sub: 'À vérifier dans Traitements',
        glyph: KGlyph.pill,
        late: true,
        toTreatments: true,
        topic: 'traitements',
      ),
  ];
  final mine = entries.where((e) => e.childId == childId).toList()
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  switch (moment) {
    case HomeMoment.rdv:
      final n = overview.openFor(rdv!).length;
      return [
        if (rdv.withVaccine)
          for (final (key, title, _) in prep)
            MomentLine(
              title,
              icon: Icons.backpack_outlined,
              prepKey: key,
              checked: rdv.prepDone.contains(key),
              topic: 'avant-rdv',
            ),
        MomentLine(
          n == 0 ? 'Pas encore de question notée' : plural(n, 'question'),
          sub: n == 0 ? '' : 'à poser',
          icon: Icons.help_outline,
          topic: 'questions',
        ),
        if (escort != null)
          MomentLine('$escort accompagne', icon: Icons.person_outline),
        if (data.careDay(childId, now).away) ?care,
        ...doses,
      ];
    case HomeMoment.matin:
      final night = sleepBetween(
        mine,
        childId,
        DateTime(now.year, now.month, now.day - 1, 19),
        now,
        now,
      );
      return [
        ?care,
        ...doses,
        if (night > Duration.zero)
          MomentLine(
            '${JournalCard.ago(night)} de dodo noté',
            sub: 'depuis hier 19h00',
            glyph: KGlyph.moon,
            topic: 'journal',
          ),
      ];
    case HomeMoment.journee:
      return [?care, ...doses];
    case HomeMoment.soir:
      final next = DateTime(now.year, now.month, now.day + 1);
      final rdvs = overview.upcoming.where(
        (a) => dayStart(a.scheduledAt) == next,
      );
      final tomorrow = careLine(data.careDay(childId, next), reminder, next);
      return [
        if (relay?.receipt case final r?)
          MomentLine(
            'Relais reçu par ${r.byName}',
            sub: 'à ${frTime(r.at)}',
            icon: Icons.done_all,
            topic: 'garde',
          ),
        if (data.careDay(childId, now).away) ?care,
        ...doses,
        for (final a in rdvs.take(1))
          MomentLine(
            'Demain, RDV à ${frTime(a.scheduledAt)}',
            sub: overview.whoOf(a),
            icon: Icons.event_outlined,
            topic: 'prochain-rdv',
          ),
        if (tomorrow != null)
          MomentLine(
            'Demain : ${tomorrow.title}',
            sub: tomorrow.sub,
            icon: tomorrow.icon,
            topic: 'garde',
          ),
      ];
    case HomeMoment.nuit:
      final asleep = mine
          .whereType<SleepSession>()
          .where((e) => e.endedAt == null)
          .firstOrNull;
      MomentLine since(String what, JournalEntry e, KGlyph g) => MomentLine(
        '$what il y a ${JournalCard.ago(now.difference(e.startedAt))}',
        sub: '${JournalCard.describe(e, now)} · ${frTime(e.startedAt)}',
        glyph: g,
        topic: 'journal',
      );
      final past = mine.where((e) => !e.startedAt.isAfter(now));
      final meal = past.where(isMeal).firstOrNull;
      final change = past.whereType<DiaperChange>().firstOrNull;
      return [
        if (meal != null) since('Dernier repas', meal, KGlyph.bottle),
        if (asleep != null)
          MomentLine(
            'Dort depuis ${JournalCard.ago(now.difference(asleep.startedAt))}',
            sub: 'endormi à ${frTime(asleep.startedAt)}',
            glyph: KGlyph.moon,
            topic: 'journal',
          ),
        if (change != null) since('Dernier change', change, KGlyph.diaper),
        ...doses,
      ];
  }
}
