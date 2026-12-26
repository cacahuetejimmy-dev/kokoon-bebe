import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/theme.dart';
import '../koko/koko_avatar.dart';
import 'coach_pointers.dart';

export 'coach_pointers.dart';

/// Bouton ou zone qu'une leçon peut montrer du doigt.
class CoachTarget extends StatefulWidget {
  const CoachTarget({super.key, required this.id, required this.child});
  final String id;
  final Widget child;

  static final _mounted = <_CoachTargetState>{};

  /// Rectangle à l'écran de la cible visible, ou null.
  static Rect? rectOf(String id) {
    for (final s in _mounted) {
      if (s.widget.id != id || !s.mounted) continue;
      if (!TickerMode.valuesOf(s.context).enabled) continue;
      final box = s.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final r = box.localToGlobal(Offset.zero) & box.size;
      if (r.width < 2 || r.height < 2) continue;
      return r;
    }
    return null;
  }

  /// Fait défiler l'écran pour que la cible soit bien visible.
  static void reveal(String id) {
    for (final s in _mounted) {
      if (s.widget.id != id || !s.mounted) continue;
      if (!TickerMode.valuesOf(s.context).enabled) continue;
      Scrollable.ensureVisible(
        s.context,
        alignment: 0.45,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      return;
    }
  }

  @override
  State<CoachTarget> createState() => _CoachTargetState();
}

class _CoachTargetState extends State<CoachTarget> {
  @override
  void initState() {
    super.initState();
    CoachTarget._mounted.add(this);
  }

  @override
  void dispose() {
    CoachTarget._mounted.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Une étape : quel bouton montrer et quoi faire.
class CoachStep {
  const CoachStep(this.target, this.title, this.text, {this.gesture = 'tap'});

  /// Cible à montrer (null = simple explication, bouton Suivant).
  final String? target;
  final String title;
  final String text;

  /// tap : toucher ; record : mini-démo de l'enregistrement (appuyer,
  /// parler, arrêter) ; photo : mini-démo de la prise de photo.
  final String gesture;
}

class Lesson {
  const Lesson(
    this.id,
    this.title,
    this.icon,
    this.steps, {
    this.inDemo = false,
  });
  final String id;
  final String title;
  final IconData icon;
  final List<CoachStep> steps;

  /// Se joue dans la démo : rien n'est créé dans vos vraies données.
  final bool inDemo;
}

const lessons = <Lesson>[
  Lesson('repas', 'Noter un repas ou une tétée', Icons.restaurant, [
    CoachStep(
      'j-repas',
      'Touchez « Repas »',
      'Sur l’accueil, dans le journal de bébé.',
    ),
    CoachStep(
      'meal-type',
      'Choisissez le type',
      'Tétée, Biberon ou Vrai repas : touchez celui qui convient.',
    ),
    CoachStep(
      'breast-left',
      'Lancez le chrono',
      'Pour une tétée, touchez le sein : le chrono démarre. Touchez-le à '
          'nouveau pour faire une pause, l’autre sein pour changer.',
    ),
    CoachStep(
      'meal-done',
      'Terminez',
      'Touchez ici quand c’est fini : c’est noté pour les deux parents.',
    ),
  ]),
  Lesson('frise', 'Voir la journée d’un coup d’œil', Icons.timeline, [
    CoachStep(
      'j-frise',
      'Glissez vers la droite',
      'C’est la journée : dodos, repas et changes. Glissez pour revoir hier '
          'et les jours d’avant, touchez un repère pour le détail.',
    ),
  ]),
  Lesson('meteo', 'Habiller bébé selon la météo', Icons.wb_sunny_outlined, [
    CoachStep(
      'home-meteo',
      'Touchez la météo',
      'La carte dit comment habiller bébé et quoi prendre pour la '
          'poussette. Touchez-la pour le détail, heure par heure.',
    ),
    CoachStep(
      'meteo-ville',
      'Choisissez le lieu',
      'Touchez ici pour changer l’endroit suivi par la météo.',
    ),
    CoachStep(
      'meteo-ici',
      'Utilisez votre position',
      'La météo suit alors le téléphone, même en vacances. Sinon, tapez '
          'le nom de votre ville en dessous.',
    ),
  ]),
  Lesson('dictee', 'Dicter le journal à Koko', Icons.mic, [
    CoachStep(
      'j-dictee',
      'Touchez « Dicter à Koko »',
      'Sur l’accueil, dans le journal de bébé.',
    ),
    CoachStep(
      'dict-stop',
      'Parlez, puis « J’ai fini »',
      'Par exemple : « Lou a bu 120 à 14 h, change à 14 h 30 ».',
    ),
    CoachStep(
      'dict-save',
      'Vérifiez, puis enregistrez',
      'Corrigez l’heure ou la quantité, décochez ce qui est faux : rien '
          'n’est noté avant ce bouton.',
    ),
  ], inDemo: true),
  Lesson(
    'question',
    'Noter une question pour le pédiatre',
    Icons.help_outline,
    [
      CoachStep(
        'home-question',
        'Touchez ici',
        '« Noter une question pour le pédiatre », sur l’accueil.',
      ),
      CoachStep(
        'q-field',
        'Écrivez votre question',
        'Telle qu’elle vous vient, même en vrac.',
      ),
      CoachStep(
        'q-important',
        'Importante ?',
        'Cochez ici pour qu’elle passe en premier le jour du RDV.',
      ),
      CoachStep(
        'q-save',
        'Enregistrez',
        'Elle est rangée pour le prochain RDV, chez les deux parents.',
      ),
    ],
  ),
  Lesson('rdv', 'Ajouter un RDV', Icons.event, [
    CoachStep('tab-agenda', 'Ouvrez RDV', 'L’onglet RDV, dans le menu du bas.'),
    CoachStep('add-rdv', 'Touchez « + RDV »', 'En bas à droite.'),
    CoachStep(
      'rdv-save',
      'Remplissez puis ajoutez',
      'Date, heure, médecin et motif, puis touchez ici. Pour un vaccin, '
          'cochez « RDV avec vaccin » : le mémo s’ajoute tout seul.',
    ),
  ]),
  Lesson('consult', 'Enregistrer une consultation', Icons.mic, [
    CoachStep(
      'consult-btn',
      'Le jour J : Consulter',
      'Le gros bouton rouge au centre du menu.',
    ),
    CoachStep(
      'consult-now',
      'Démarrez',
      'Choisissez le RDV prévu, ou « RDV imprévu » puis touchez ici.',
    ),
    CoachStep(
      'consent-yes',
      'Demandez l’accord, puis enregistrez',
      'Demandez d’abord au médecin s’il est d’accord. S’il dit oui, '
          'touchez ici : l’enregistrement démarre.',
      gesture: 'record',
    ),
    CoachStep(
      'consult-finish',
      'Posez vos questions, puis terminez',
      'Les questions s’affichent une à une. À la fin, touchez ici : '
          'l’IA prépare le résumé à valider.',
    ),
    CoachStep(
      'rx-photo',
      'Une ordonnance ? Photographiez-la',
      'Touchez ici, cadrez l’ordonnance : je la range et je propose le '
          'planning des prises, à vérifier par vous.',
      gesture: 'photo',
    ),
    CoachStep(
      'report-done',
      'Validez',
      'Relisez, puis touchez ici : le RDV est terminé et rangé dans '
          'Dossier > Consultations.',
    ),
  ], inDemo: true),
  Lesson('fiche', 'Partager la fiche pour le médecin', Icons.picture_as_pdf, [
    CoachStep('tab-dossier', 'Ouvrez le Dossier', 'Dans le menu du bas.'),
    CoachStep(
      'dossier-fiche',
      'Touchez « Fiche pour le médecin »',
      'Une page avec vos questions, les traitements, les allergies et la '
          'croissance.',
    ),
    CoachStep(
      'fiche-share',
      'Relisez, puis partagez',
      'Le PDF se fait sur le téléphone. Vous choisissez à qui l’envoyer, ou '
          'vous montrez simplement l’écran.',
    ),
  ]),
  Lesson('ordonnance', 'Photographier une ordonnance', Icons.receipt_long, [
    CoachStep('tab-dossier', 'Ouvrez le Dossier', 'Dans le menu du bas.'),
    CoachStep(
      'dtab-documents',
      'Onglet Documents',
      'Faites glisser les onglets si besoin, puis touchez Documents.',
    ),
    CoachStep(
      'doc-photo',
      'Photographiez',
      'Touchez ici et cadrez l’ordonnance à plat, bien éclairée.',
      gesture: 'photo',
    ),
  ]),
  Lesson('preuve', 'Ajouter une photo ou une vidéo', Icons.photo_camera, [
    CoachStep('tab-dossier', 'Ouvrez le Dossier', 'Dans le menu du bas.'),
    CoachStep(
      'dtab-preuves',
      'Onglet Preuves',
      'Faites glisser les onglets si besoin, puis touchez Preuves.',
    ),
    CoachStep(
      'ev-photo',
      'Photo, vidéo ou son',
      'Touchez Photo (ou Vidéo, Son à côté). Elle ne va pas dans votre '
          'galerie, et vous la rattachez à un RDV.',
      gesture: 'photo',
    ),
  ]),
  Lesson('vaccin', 'Cocher un vaccin fait', Icons.vaccines, [
    CoachStep('tab-dossier', 'Ouvrez le Dossier', 'Dans le menu du bas.'),
    CoachStep('dtab-vaccins', 'Onglet Vaccins', 'Touchez Vaccins.'),
    CoachStep(
      'vaccine-first',
      'Touchez le rond',
      'Il devient une coche verte. Vous pouvez noter la date et le lot.',
    ),
  ]),
];

/// Surcouche de leçon : surligne le vrai bouton, un doigt animé appuie
/// dessus, et la leçon avance quand vous appuyez au bon endroit.
class CoachOverlay extends StatefulWidget {
  const CoachOverlay({
    super.key,
    required this.lesson,
    required this.onClose,
    this.pointer = CoachPointer.bebe,
  });
  final Lesson lesson;
  final VoidCallback onClose;
  final CoachPointer pointer;

  @override
  State<CoachOverlay> createState() => _CoachOverlayState();
}

class _CoachOverlayState extends State<CoachOverlay>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  int _i = 0;
  Rect? _rect;

  /// Horloge lente (0→1 en 4 cycles) pour la mini-démo du geste.
  int _cycle = 0;
  double _last = 0;
  double get _demo => ((_cycle % 4) + _anim.value) / 4;

  @override
  void initState() {
    super.initState();
    if (!kokoAnimationsDisabled) {
      _anim.repeat();
    } else {
      _anim.value = 0.5;
    }
    _anim.addListener(_track);
    WidgetsBinding.instance.addPostFrameCallback((_) => _track());
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  List<CoachStep> get _steps => widget.lesson.steps;
  CoachStep get _step => _steps[_i];

  /// Suit la cible (elle bouge quand on fait défiler) et avance tout seul
  /// quand l'étape suivante apparaît à l'écran.
  void _track() {
    if (!mounted) return;
    if (_anim.value < _last) _cycle++;
    _last = _anim.value;
    final r = _step.target == null ? null : CoachTarget.rectOf(_step.target!);
    if (_i + 1 < _steps.length && r == null) {
      final nextT = _steps[_i + 1].target;
      if (nextT != null && CoachTarget.rectOf(nextT) != null) {
        setState(() {
          _i++;
          _rect = CoachTarget.rectOf(nextT);
        });
        return;
      }
    }
    if (r != null && _revealed != _i) {
      _revealed = _i;
      final screen = MediaQuery.sizeOf(context);
      // Sous le menu du bas ou hors de l'écran : on fait défiler.
      if (r.top < 80 || r.bottom > screen.height - 110) {
        CoachTarget.reveal(_step.target!);
      }
    }
    if (r != _rect) setState(() => _rect = r);
  }

  int _revealed = -1;

  void _next() {
    if (_i + 1 >= _steps.length) {
      widget.onClose();
      return;
    }
    Haptics.tap(context);
    setState(() => _i++);
    _track();
  }

  /// Appui au bon endroit : on passe à l'étape suivante juste après.
  void _pointerUp(PointerUpEvent e) {
    final r = _rect;
    if (r == null || !r.inflate(6).contains(e.position)) return;
    final at = _i;
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      // Déjà passé à l'étape suivante tout seul : ne pas sauter une étape.
      if (!mounted || _i != at) return;
      final still = _step.target == null
          ? null
          : CoachTarget.rectOf(_step.target!);
      // Si l'écran a changé (fenêtre ouverte…), _track avance déjà.
      if (still != null || _i + 1 >= _steps.length) _next();
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final box = context.findRenderObject();
    // La surcouche peut être décalée (largeur de téléphone sur le web).
    final origin = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero)
        : Offset.zero;
    final r = _rect?.shift(-origin);
    final cardTop = r == null || r.center.dy > size.height * 0.5;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerUp: _pointerUp,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) => CustomPaint(
                  size: Size.infinite,
                  painter: _SpotlightPainter(
                    rect: r,
                    t: _anim.value,
                    color: KColors.accent,
                    halo: false,
                  ),
                ),
              ),
            ),
          ),
          if (r != null)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (context, _) => Stack(
                    clipBehavior: Clip.none,
                    children: [_pointer(r, _anim.value, widget.pointer)],
                  ),
                ),
              ),
            ),
          Positioned(
            left: 12,
            right: 12,
            top: cardTop ? MediaQuery.paddingOf(context).top + 12 : null,
            bottom: cardTop ? null : 110,
            child: _card(context),
          ),
        ],
      ),
    );
  }

  Widget _pointer(Rect r, double t, CoachPointer style) {
    // Appui : arrive en biais, presse (rétrécit), repart un peu.
    final press = t < 0.5 ? math.sin(t / 0.5 * math.pi) : 0.0;
    const scale = 0.9;
    final tip = PointerGraphic.tipOffset(scale);
    final size = PointerGraphic.sizeFor(scale);
    final c = r.center;
    final away = 16 * (1 - press);
    return Positioned(
      left: c.dx - tip.dx + away,
      // Jamais sous le bord de l'écran.
      top: math.min(
        c.dy - tip.dy + away,
        MediaQuery.sizeOf(context).height - size.height - 4,
      ),
      child: Transform.scale(
        alignment: Alignment(
          -1 + 2 * tip.dx / size.width,
          -1 + 2 * tip.dy / size.height,
        ),
        scale: 1 - press * 0.12,
        child: DecoratedBox(
          decoration: const BoxDecoration(),
          child: PointerGraphic(pointer: style, scale: scale),
        ),
      ),
    );
  }

  Widget _card(BuildContext context) {
    final last = _i == _steps.length - 1;
    final waiting = _step.target != null && _rect == null;
    return Material(
      color: KColors.hero,
      elevation: 10,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KokoAvatar(size: 40, animate: !kokoAnimationsDisabled),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.lesson.title} · ${_i + 1}/${_steps.length}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        _step.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      if (_step.gesture != 'tap')
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: AnimatedBuilder(
                            animation: _anim,
                            builder: (context, _) => GestureDemo(
                              kind: _step.gesture,
                              t: _demo,
                              pointer: widget.pointer,
                            ),
                          ),
                        ),
                      const SizedBox(height: 2),
                      Text(
                        waiting
                            ? '${_step.text}\n(Continuez sur l’écran : je vous '
                                  'montre dès que le bouton apparaît.)'
                            : _step.text,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                TextButton(
                  onPressed: widget.onClose,
                  child: const Text(
                    'Quitter',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _next,
                  child: Text(
                    last ? 'Terminé' : 'Suivant',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Voile léger avec un trou lumineux qui pulse autour du bon bouton.
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.rect,
    required this.t,
    required this.color,
    required this.halo,
  });
  final Rect? rect;
  final double t;
  final Color color;
  final bool halo;

  @override
  void paint(Canvas canvas, Size size) {
    final r = rect;
    final veil = Paint()..color = Colors.black.withValues(alpha: 0.42);
    if (r == null) {
      canvas.drawRect(Offset.zero & size, veil);
      return;
    }
    final hole = RRect.fromRectAndRadius(
      r.inflate(6),
      const Radius.circular(16),
    );
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRRect(hole),
      veil,
    );
    // Contour qui pulse + onde au moment de l'appui.
    canvas.drawRRect(
      hole,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.9),
    );
    final wave = (t * 2) % 1;
    canvas.drawCircle(
      r.center,
      14 + wave * (halo ? 60 : 36),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = halo ? 5 : 3
        ..color = (halo ? color : Colors.white).withValues(
          alpha: (1 - wave) * 0.85,
        ),
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.rect != rect || old.t != t || old.halo != halo;
}

/// Mini-démo animée d'un geste complet, jouée dans la carte de la leçon :
/// enregistrement (appuyer, ça enregistre, arrêter) ou photo (viser,
/// déclencher, c'est rangé).
class GestureDemo extends StatelessWidget {
  const GestureDemo({
    super.key,
    required this.kind,
    required this.t,
    this.pointer = CoachPointer.bebe,
  });
  final String kind;
  final double t;
  final CoachPointer pointer;

  @override
  Widget build(BuildContext context) {
    final record = kind == 'record';
    // 4 temps : viser, appuyer, en cours, fini.
    final phase = (t * 4).floor().clamp(0, 3);
    final local = t * 4 - phase;
    final pressing = phase == 1 && local < 0.5;
    final String label;
    final Widget screen;
    if (record) {
      label = switch (phase) {
        0 => '1. Accord du médecin',
        1 => '2. Touchez « Oui, on enregistre »',
        2 => '3. Ça enregistre pendant le RDV',
        _ => '4. « Terminer » arrête et prépare le résumé',
      };
      final secs = phase >= 2 ? ((phase - 2 + local) * 30).round() : 0;
      screen = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            phase >= 2 ? Icons.fiber_manual_record : Icons.mic,
            color: phase >= 2
                ? Color.lerp(
                    const Color(0xFFFF6B5E),
                    Colors.white,
                    (math.sin(local * math.pi * 4) + 1) / 4,
                  )
                : Colors.white,
            size: 26,
          ),
          Text(
            phase >= 2
                ? '00:${secs.toString().padLeft(2, '0')}'
                : (phase == 0 ? '?' : 'REC'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      );
    } else {
      label = switch (phase) {
        0 => '1. Cadrez le document, à plat',
        1 => '2. Touchez le déclencheur',
        2 => '3. Clic ! La photo est prise',
        _ => '4. Rangée dans le dossier, pas dans la galerie',
      };
      screen = Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            phase == 3 ? Icons.check_circle : Icons.receipt_long,
            color: phase == 3 ? const Color(0xFF7BD389) : Colors.white,
            size: 30,
          ),
          if (phase == 2)
            Container(color: Colors.white.withValues(alpha: (1 - local) * 0.9)),
        ],
      );
    }
    return Row(
      children: [
        // Petit téléphone qui joue le geste.
        Container(
          width: 54,
          height: 76,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white38, width: 2),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: screen,
                ),
              ),
              if (phase == 1)
                Positioned(
                  left: 27 - PointerGraphic.tipOffset(0.42).dx,
                  top: (pressing ? 44 : 54) - PointerGraphic.tipOffset(0.42).dy,
                  child: PointerGraphic(pointer: pointer, scale: 0.42),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
