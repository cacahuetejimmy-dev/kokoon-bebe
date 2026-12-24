import '../../core/models/family.dart';
import '../../core/models/pediatric.dart';
import '../../core/models/treatment.dart';
import '../agenda/care_tab.dart' show hm;
import '../family_data/family_data.dart';

import 'package:flutter/foundation.dart';

enum ReminderKind { leave, dose, appointment }

/// Rappel arrivé sur le téléphone, à remontrer par Koko à l'ouverture de
/// l'appli (le point de notification seul ne dit pas de quoi il s'agit).
class ReminderNotice {
  const ReminderNotice({
    required this.kind,
    required this.title,
    required this.body,
    this.count = 1,
  });
  final ReminderKind kind;
  final String title;
  final String body;

  /// Nombre de rappels arrivés (le plus récent est affiché).
  final int count;
}

/// Dernier rappel arrivé et pas encore vu dans l'appli.
final reminderNotice = ValueNotifier<ReminderNotice?>(null);

/// Un rappel à programmer sur le téléphone.
class Reminder {
  const Reminder({
    required this.id,
    required this.kind,
    required this.at,
    required this.title,
    required this.body,
  });
  final int id;
  final ReminderKind kind;
  final DateTime at;
  final String title;
  final String body;

  @override
  String toString() => '$kind $at $title · $body';
}

/// Rappels des [days] prochains jours pour la personne [me] :
/// - partir du travail (garde : jours où elle récupère l'enfant, ou personne
///   n'est indiqué) ;
/// - prises de traitement données par les parents, pas encore cochées ;
/// - RDV : la veille au soir et [rdvMinutesBefore] avant.
List<Reminder> planReminders(
  FamilyData data, {
  required String meLabel,
  required DateTime now,
  bool leave = true,
  bool doses = true,
  bool appointments = true,
  int days = 7,
  int rdvMinutesBefore = 60,
}) {
  final out = <Reminder>[];
  var n = 0;
  void add(ReminderKind k, DateTime at, String title, String body) {
    if (!at.isAfter(now)) return;
    out.add(
      Reminder(id: 1000 + n++, kind: k, at: at, title: title, body: body),
    );
  }

  final today = DateTime(now.year, now.month, now.day);
  for (var i = 0; i < days; i++) {
    final day = today.add(Duration(days: i));
    for (final c in data.children) {
      if (leave) {
        final care = data.careDay(c.id, day);
        final reminder = data.planOf(c.id)?.leaveReminderMinutes ?? 40;
        final mine =
            care.pickBy == null ||
            care.pickBy!.toLowerCase() == meLabel.toLowerCase() ||
            FamilyWords.who(care.pickBy!) == FamilyWords.who(meLabel);
        if (care.away && care.pickMinutes != null && mine) {
          final at = day.add(Duration(minutes: care.pickMinutes! - reminder));
          add(
            ReminderKind.leave,
            at,
            'Partir pour récupérer ${c.firstName}',
            '${care.keeper.label} à ${hm(care.pickMinutes)}, '
                'il est temps de partir.',
          );
        }
      }
    }
    if (doses) {
      for (final d in data.dosesOn(null, day)) {
        if (d.given != null || d.giver != Giver.parents) continue;
        final child = data.child(d.treatment.childId)?.firstName ?? '';
        add(
          ReminderKind.dose,
          d.due,
          '${d.treatment.medication} · $child',
          '${d.plan.slot.label} : ${d.treatment.dose}. '
              'Cochez la prise dans Kokoon une fois donnée.',
        );
      }
    }
  }

  if (appointments) {
    final end = today.add(Duration(days: days + 1));
    for (final a in data.appointments) {
      if (a.status != AppointmentStatus.planned) continue;
      if (a.scheduledAt.isBefore(now) || a.scheduledAt.isAfter(end)) continue;
      final child = data.child(a.childId)?.firstName ?? '';
      final pro =
          data.practitioners
              .where((p) => p.id == a.practitionerId)
              .firstOrNull
              ?.name ??
          'RDV';
      final when = hm(a.scheduledAt.hour * 60 + a.scheduledAt.minute);
      final eve = DateTime(
        a.scheduledAt.year,
        a.scheduledAt.month,
        a.scheduledAt.day - 1,
        20,
      );
      add(
        ReminderKind.appointment,
        eve,
        'Demain : $pro à $when',
        'RDV de $child${a.withVaccine ? ' · vaccin : patch 1 h avant, vaccin à sortir du frigo' : ''}. '
            'Vérifiez vos questions.',
      );
      add(
        ReminderKind.appointment,
        a.scheduledAt.subtract(Duration(minutes: rdvMinutesBefore)),
        'RDV dans ${rdvMinutesBefore ~/ 60 > 0 ? '${rdvMinutesBefore ~/ 60} h' : '$rdvMinutesBefore min'} : $pro',
        'RDV de $child à $when. Touchez Consulter une fois sur place.',
      );
    }
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  // Android limite le nombre d'alarmes : on garde les plus proches.
  return out.take(60).toList();
}
