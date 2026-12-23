import '../../app/prefs.dart';
import '../../core/models/treatment.dart';
import '../../core/models/child.dart';
import '../../core/models/childcare.dart';
import '../agenda/agenda_logic.dart';
import '../family_data/family_data.dart';
import '../questions/frequent_questions.dart' show ageInMonths;
import 'age_tips.dart';

enum KokoAction {
  addQuestion,
  openAppointment,
  openTreatments,
  openAgenda,
  openDossier,
  none,
}

class KokoTip {
  const KokoTip(
    this.id,
    this.text, {
    this.action = KokoAction.none,
    this.cta,
    this.celebration = false,
    this.progress,
  });
  final String id;
  final String text;
  final KokoAction action;
  final String? cta;
  final bool celebration;

  /// Jauge « RDV prêt à X % » (0–1).
  final double? progress;
}

/// Le conseil le plus utile du moment, dans le ton choisi. Jamais un avis
/// médical : seulement de l'organisation.
KokoTip? kokoTip({
  required Child child,
  required PediatricOverview o,
  required FamilyData data,
  required KokoTone tone,
  required String name,
  required Set<String> dismissed,
}) => kokoTips(
  child: child,
  o: o,
  data: data,
  tone: tone,
  name: name,
  dismissed: dismissed,
).first;

/// Examens obligatoires de l'enfant (en mois), carnet de santé 2025.
const mandatoryExamMonths = [1, 2, 3, 4, 5, 6, 9, 11, 12, 13, 16, 24];

/// Tous les conseils du moment, du plus utile au plus calme. Il y en a
/// toujours au moins un : Koko ne disparaît jamais de l'accueil.
List<KokoTip> kokoTips({
  required Child child,
  required PediatricOverview o,
  required FamilyData data,
  required KokoTone tone,
  required String name,
  required Set<String> dismissed,
}) {
  String say(String doux, String pro, String bref) => switch (tone) {
    KokoTone.doux => doux,
    KokoTone.pro => pro,
    KokoTone.bref => bref,
  };
  final now = data.now;
  final tips = <KokoTip>[];

  // 1. Une prise en retard aujourd'hui.
  final late = data
      .dosesOn(child.id, now)
      .where(
        (d) =>
            !d.done &&
            d.due.isBefore(now.subtract(const Duration(minutes: 30))),
      )
      .toList();
  if (late.isNotEmpty) {
    final d = late.first;
    tips.add(
      KokoTip(
        'late-${d.treatment.id}-${d.plan.slot.name}-${now.day}',
        say(
          '${d.treatment.medication} de ${d.plan.slot.label.toLowerCase()} n’est pas encore cochée. Si elle est donnée, un geste suffit.',
          'Prise non cochée : ${d.treatment.medication} (${d.plan.slot.label.toLowerCase()}).',
          '${d.treatment.medication} à cocher.',
        ),
        action: KokoAction.openTreatments,
        cta: 'Voir les prises',
      ),
    );
  }

  // 2. Prochain RDV : préparer les questions.
  final next = o.next;
  if (next != null) {
    final days = DateTime(
      next.scheduledAt.year,
      next.scheduledAt.month,
      next.scheduledAt.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    final open = o.openFor(next).length;
    final ready = (open / 3).clamp(0.0, 1.0);
    if (days <= 10) {
      if (open == 0) {
        tips.add(
          KokoTip(
            'prep-${next.id}',
            say(
              'RDV ${days == 0 ? 'aujourd’hui' : 'dans $days jour${days > 1 ? 's' : ''}'} pour ${child.firstName}. Notez vos questions maintenant, je vous les ressortirai au cabinet.',
              'RDV dans $days j. Aucune question préparée.',
              'RDV J-$days : 0 question.',
            ),
            action: KokoAction.addQuestion,
            cta: 'Ajouter une question',
            progress: 0,
          ),
        );
      } else {
        tips.add(
          KokoTip(
            'ready-${next.id}-$open',
            say(
              'RDV prêt à ${(ready * 100).round()} % : $open question${open > 1 ? 's' : ''} pour le pédiatre.${ready < 1 ? ' Une autre idée ?' : ' Bravo, rien ne sera oublié.'}',
              'RDV prêt à ${(ready * 100).round()} % ($open questions).',
              'Prêt à ${(ready * 100).round()} %.',
            ),
            action: ready < 1
                ? KokoAction.addQuestion
                : KokoAction.openAppointment,
            cta: ready < 1 ? 'Ajouter' : 'Voir le RDV',
            celebration: ready >= 1,
            progress: ready,
          ),
        );
      }
    }
  }

  // 3. Pas de mesure récente pour un bébé de moins d'un an.
  final ageDays = now.difference(child.birthDate).inDays;
  if (ageDays < 365) {
    tips.add(
      KokoTip(
        'weigh-${child.id}-${now.year}-${now.month}',
        say(
          'Vous avez pesé ${child.firstName} récemment ? Ajoutez la mesure, la courbe se met à jour toute seule.',
          'Ajoutez les dernières mesures pour suivre la courbe.',
          'Nouvelle mesure ?',
        ),
        action: KokoAction.openDossier,
        cta: 'Ouvrir la courbe',
      ),
    );
  }

  // 4. Célébration : toutes les prises du jour données.
  final today = data.dosesOn(child.id, now);
  if (today.isNotEmpty && today.every((d) => d.done)) {
    tips.insert(
      0,
      KokoTip(
        'alldone-${child.id}-${now.day}',
        say(
          'Toutes les prises du jour sont données. Belle équipe ! 🎉',
          'Toutes les prises du jour sont données.',
          'Prises du jour : ✓',
        ),
        celebration: true,
      ),
    );
  }

  // 5. Vaccin demain ou aujourd'hui : le mémo patch + frigo.
  if (next != null && next.withVaccine) {
    final days = DateTime(
      next.scheduledAt.year,
      next.scheduledAt.month,
      next.scheduledAt.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (days <= 1) {
      tips.insert(
        0,
        KokoTip(
          'vaccine-${next.id}',
          say(
            'Vaccin ${days == 0 ? 'aujourd’hui' : 'demain'} 💉 Posez le patch anesthésiant 45 min à 1 h avant, et sortez le vaccin du frigo au moment de partir.',
            'Vaccin ${days == 0 ? 'aujourd’hui' : 'demain'} : patch 45 min avant, vaccin à sortir du frigo.',
            'Vaccin : patch + frigo.',
          ),
          action: KokoAction.openAppointment,
          cta: 'Voir le mémo',
        ),
      );
    }
  }

  // 6. Mois-anniversaire : un petit moment à fêter.
  final months =
      (now.year - child.birthDate.year) * 12 +
      now.month -
      child.birthDate.month;
  if (now.day == child.birthDate.day && months > 0 && months <= 36) {
    tips.insert(
      0,
      KokoTip(
        'bday-${child.id}-$months',
        months % 12 == 0
            ? '🎂 ${child.firstName} fête ses ${months ~/ 12} an${months >= 24 ? 's' : ''} aujourd’hui ! Une nouvelle mesure pour la courbe ?'
            : '🎈 ${child.firstName} a $months mois aujourd’hui ! Une nouvelle mesure pour la courbe ?',
        action: KokoAction.openDossier,
        cta: 'Ajouter une mesure',
        celebration: true,
      ),
    );
  }

  // 7. Examen obligatoire bientôt, sans RDV prévu.
  final ageMonths = ageDays / 30.44;
  for (final m in mandatoryExamMonths) {
    if (ageMonths < m - 0.7 || ageMonths > m + 0.5) continue;
    final soon = o.upcoming.any(
      (a) =>
          a.childId == child.id && a.scheduledAt.difference(now).inDays <= 45,
    );
    if (!soon) {
      tips.add(
        KokoTip(
          'exam-${child.id}-$m',
          say(
            'L’examen obligatoire ${m == 1 ? 'du 1er mois' : 'du ${m}e mois'} approche pour ${child.firstName}, et aucun RDV n’est encore pris. On le cale ensemble ?',
            'Examen obligatoire ${m == 1 ? 'du 1er mois' : 'du ${m}e mois'} : aucun RDV prévu.',
            'Examen du ${m}e mois à prévoir.',
          ),
          action: KokoAction.openAgenda,
          cta: 'Prévoir le RDV',
        ),
      );
    }
    break;
  }

  // 8. Demain, la garde change (fermeture, vacances…).
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final usual =
      data.planOf(child.id)?.dayOf(tomorrow) ??
      CarePlan.defaultDays[tomorrow.weekday]!;
  final real = data.careDay(child.id, tomorrow);
  if (real.keeper != usual.keeper) {
    tips.add(
      KokoTip(
        'care-${child.id}-${tomorrow.day}',
        say(
          'Demain, ce n’est pas la garde habituelle : ${child.firstName} est avec ${real.keeper.label.toLowerCase()}. Tout le monde est prévenu ?',
          'Garde modifiée demain : ${real.keeper.label.toLowerCase()}.',
          'Demain : ${real.keeper.label.toLowerCase()}.',
        ),
        action: KokoAction.openAgenda,
        cta: 'Voir le calendrier',
      ),
    );
  }

  // 9. Deux RDV le même jour dans le mois qui vient.
  final byDay = <DateTime, int>{};
  for (final a in o.upcoming) {
    if (a.scheduledAt.difference(now).inDays > 31) continue;
    final d = DateTime(
      a.scheduledAt.year,
      a.scheduledAt.month,
      a.scheduledAt.day,
    );
    byDay[d] = (byDay[d] ?? 0) + 1;
  }
  final busy = byDay.entries.where((e) => e.value >= 2).firstOrNull;
  if (busy != null) {
    tips.add(
      KokoTip(
        'busy-${busy.key.month}-${busy.key.day}',
        say(
          '${busy.value} RDV le ${busy.key.day}/${busy.key.month} : qui accompagne qui ? Je peux vous aider à répartir.',
          '${busy.value} RDV le ${busy.key.day}/${busy.key.month}.',
          'Journée chargée le ${busy.key.day}/${busy.key.month}.',
        ),
        action: KokoAction.openAgenda,
        cta: 'Voir le jour',
      ),
    );
  }

  final live = tips.where((t) => !dismissed.contains(t.id)).toList();

  // Rien d'urgent : Koko reste là, avec un point sur la suite.
  String nextText() {
    if (next == null) {
      return say(
        'Tout est calme pour ${child.firstName}. Pensez à ajouter le prochain RDV, je vous aiderai à le préparer.',
        'Aucun RDV prévu pour ${child.firstName}.',
        'Aucun RDV prévu.',
      );
    }
    final days = DateTime(
      next.scheduledAt.year,
      next.scheduledAt.month,
      next.scheduledAt.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    final when = days < 14
        ? 'dans $days jours'
        : 'dans ${(days / 7).round()} semaines';
    return say(
      'Tout est à jour. Prochain RDV $when : notez les questions au fil de l’eau, je les garde pour le jour J.',
      'À jour. Prochain RDV $when.',
      'RDV $when.',
    );
  }

  // Repères officiels selon l'âge (sources citées, jamais de diagnostic).
  final official = ageTipTexts(
    ageInMonths(child.birthDate, now),
    now.difference(child.birthDate).inDays,
  );
  return [
    ...live,
    // Un repère officiel par jour sur la carte (les autres via Koko flottant).
    if (official.isNotEmpty)
      KokoTip(
        'age-${now.day}',
        official[(now.day + now.month) % official.length],
      ),
    KokoTip(
      'calm',
      nextText(),
      action: next == null ? KokoAction.openAgenda : KokoAction.addQuestion,
      cta: next == null ? 'Ajouter un RDV' : 'Noter une question',
    ),
  ];
}
