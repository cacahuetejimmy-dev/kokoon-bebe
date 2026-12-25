import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/stethoscope_icon.dart';
import '../../app/theme.dart';

/// Une étape de la visite guidée de la démo.
class TourStep {
  const TourStep(this.tab, this.icon, this.title, this.text);
  final String tab;
  final Widget icon;
  final String title;
  final String text;
}

const tourSteps = <TourStep>[
  TourStep(
    'home',
    Icon(Icons.dashboard_outlined),
    'L’accueil, votre tableau de bord',
    'Prochain RDV, traitements du jour, garde et conseils de Koko : '
        'l’essentiel en un coup d’œil.',
  ),
  TourStep(
    'home',
    Icon(Icons.child_care),
    'Le journal de bébé',
    'Touchez 🍼 Repas, 😴 Dodo, 🧷 Change ou 🌡️ Temp. : c’est noté en un '
        'geste. La tétée a son chrono gauche / droite.',
  ),
  TourStep(
    'questions',
    Icon(Icons.help_outline),
    'Les questions pour le pédiatre',
    'Notez une question dès qu’elle vous vient, ou cochez-en dans '
        '« Questions fréquentes ». La synthèse du journal en propose aussi.',
  ),
  TourStep(
    'agenda',
    Icon(Icons.event),
    'RDV, calendrier et garde',
    '« + RDV » pour un rendez-vous, le calendrier pour vacances et '
        'fermetures, la semaine type pour qui dépose et qui récupère.',
  ),
  TourStep(
    'agenda',
    StethoscopeIcon(),
    'Le jour J : Consulter',
    'Le gros bouton rouge au centre : accord du médecin, enregistrement, '
        'questions une à une, puis compte-rendu et ordonnance.',
  ),
  TourStep(
    'dossier',
    Icon(Icons.folder_outlined),
    'Le dossier santé',
    'Consultations passées, courbes, vaccins, ordonnances et preuves '
        '(photos, vidéos, sons) de chaque enfant.',
  ),
  TourStep(
    'sos',
    Icon(Icons.sos),
    'SOS',
    'Les numéros d’urgence et vos proches en un geste, avec la fiche à '
        'lire au téléphone.',
  ),
  TourStep(
    'home',
    Icon(Icons.tune),
    'À vous de jouer',
    'Réglages (en haut à droite) : couleurs, police, vibrations, rappels, '
        'widgets, et l’aide en questions-réponses. Koko vous suit de page '
        'en page : glissez-le s’il gêne.',
  ),
];

/// Carte de visite guidée, posée en bas de l'écran pendant la démo.
class DemoTour extends StatefulWidget {
  const DemoTour({super.key, required this.onTab, required this.onClose});
  final void Function(String tab) onTab;
  final VoidCallback onClose;

  /// Les tests de parcours la coupent.
  static bool enabled = true;

  @override
  State<DemoTour> createState() => _DemoTourState();
}

class _DemoTourState extends State<DemoTour> {
  int _i = 0;

  void _go(int i) {
    Haptics.tap(context);
    setState(() => _i = i);
    widget.onTab(tourSteps[i].tab);
  }

  @override
  Widget build(BuildContext context) {
    final step = tourSteps[_i];
    final last = _i == tourSteps.length - 1;
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Material(
            elevation: 10,
            color: KColors.hero,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Column(
                  key: ValueKey(_i),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: IconTheme(
                            data: const IconThemeData(
                              color: Colors.white,
                              size: 26,
                            ),
                            child: Center(child: step.icon),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            step.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fermer la visite',
                          onPressed: widget.onClose,
                          icon: const Icon(Icons.close, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.text,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var k = 0; k < tourSteps.length; k++)
                          Container(
                            width: k == _i ? 16 : 6,
                            height: 6,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: k == _i ? Colors.white : Colors.white38,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        const Spacer(),
                        if (_i > 0)
                          TextButton(
                            onPressed: () => _go(_i - 1),
                            child: const Text(
                              'Précédent',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: KColors.hero,
                          ),
                          onPressed: last ? widget.onClose : () => _go(_i + 1),
                          child: Text(
                            last
                                ? 'C’est parti'
                                : 'Suivant ${_i + 1}/${tourSteps.length}',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
