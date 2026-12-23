import 'package:material_ui/material_ui.dart';

import '../help/help_screen.dart';
import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import 'koko_avatar.dart';

/// Écrans qui ont une aide de l'assistant.
enum HelpTopic {
  questions,
  rdv,
  calendrier,
  garde,
  bilan,
  dossier,
  traitements,
}

const _help = <HelpTopic, (String, List<String>)>{
  HelpTopic.questions: (
    'La boîte à questions',
    [
      'Notez une question dès qu’elle vous vient : elle sera prête le jour du RDV.',
      '« Questions fréquentes » propose les questions les plus posées pour son âge : cochez, c’est ajouté.',
      'Activez « Important » pour la poser en premier.',
      'Pendant la consultation, chaque question se coche ou se reporte au RDV suivant.',
    ],
  ),
  HelpTopic.rdv: (
    'Vos rendez-vous',
    [
      '« + RDV » ajoute un rendez-vous, même dans plusieurs mois.',
      'Touchez un RDV pour voir ses questions, le mémo vaccin et qui accompagne.',
      'Erreur ou doublon ? Dans la fiche, menu ⋮ > Supprimer ce RDV.',
      '« Bilan du mois » compte les jours de garde et les RDV, mois par mois.',
    ],
  ),
  HelpTopic.calendrier: (
    'Le calendrier familial',
    [
      'Ajoutez vacances, fermetures de crèche ou gardes ponctuelles : la garde et les prises suivent.',
      'Chaque enfant a sa couleur, et vous pouvez créer vos catégories.',
    ],
  ),
  HelpTopic.garde: (
    'La semaine type',
    [
      'Touchez un jour pour dire qui garde, qui dépose et qui récupère.',
      '« Comme la veille » recopie les horaires, « Pareil pour les autres jours » les applique à plusieurs jours.',
      'L’alarme « partir du travail » sonne selon le délai choisi.',
    ],
  ),
  HelpTopic.bilan: (
    'Le bilan du mois',
    [
      'Les flèches changent de mois.',
      'La garde est calculée d’après la semaine type et le calendrier.',
    ],
  ),
  HelpTopic.dossier: (
    'Le dossier santé',
    [
      'Fiche, vaccins, courbes, documents et preuves de chaque enfant.',
      'Une mesure fausse ? Touchez-la dans « Courbes » pour la corriger ou la retirer.',
    ],
  ),
  HelpTopic.traitements: (
    'Les traitements',
    [
      'Chaque prise a son « qui donne » : chacun ne reçoit que les siennes.',
      'Une prise cochée l’est pour tout le monde : pas de double dose.',
    ],
  ),
};

/// Bouton « ? » de l'assistant, à mettre dans la barre du haut.
class KokoHelpButton extends StatelessWidget {
  const KokoHelpButton(this.topic, {super.key});
  final HelpTopic topic;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Aide',
    icon: const Icon(Icons.help_outline),
    onPressed: () => showKokoHelp(context, topic),
  );
}

Future<void> showKokoHelp(BuildContext context, HelpTopic topic) {
  Haptics.tap(context);
  final s = SessionScope.of(context);
  final (title, tips) = _help[topic]!;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: KColors.cream,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                KokoAvatar(size: 46, animate: s.prefs.animations),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${s.prefs.kokoName} vous explique\n$title',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final t in tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 18,
                      color: KColors.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(t)),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(c);
                openHelp(context);
              },
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Toutes les questions-réponses'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Compris'),
            ),
          ],
        ),
      ),
    ),
  );
}
