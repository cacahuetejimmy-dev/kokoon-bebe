import '../../app/prefs.dart';
import '../../core/models/treatment.dart';
import '../../core/models/child.dart';
import '../agenda/agenda_logic.dart';
import '../family_data/family_data.dart';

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

  final pick = tips.where((t) => !dismissed.contains(t.id)).firstOrNull;
  if (pick != null) return pick;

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

  return KokoTip(
    'calm',
    nextText(),
    action: next == null ? KokoAction.openAgenda : KokoAction.addQuestion,
    cta: next == null ? 'Ajouter un RDV' : 'Noter une question',
  );
}
