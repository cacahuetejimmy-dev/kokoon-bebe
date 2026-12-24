import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme.dart';

/// Présentation jouée à chaque ouverture (réglable dans Réglages > Apparence).
const introAtLaunchKey = 'welcome:introAtLaunch';

/// À chaque ouverture, une seule page : le logo se dessine, bat, monte en
/// haut, et les post-it arrivent. Un toucher passe directement au menu.
class WelcomeGate extends StatefulWidget {
  const WelcomeGate({super.key, required this.child});
  final Widget child;
  @override
  State<WelcomeGate> createState() => _WelcomeGateState();
}

enum _Step { loading, intro, app }

class _WelcomeGateState extends State<WelcomeGate> {
  _Step _step = _Step.loading;

  /// Moment montré à cette ouverture (null : toute la présentation).
  int? _scene;

  static const _nextSceneKey = 'intro_next_scene';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then(_ready, onError: (_) => _ready(null));
  }

  void _ready(SharedPreferences? p) {
    if (!mounted || _step != _Step.loading) return;
    final intro = p?.getBool(introAtLaunchKey) ?? true;
    if (intro && p != null) {
      // Une seule étape par ouverture (Avant, Pendant ou Après le RDV),
      // à tour de rôle : courte, comme le veut Elodie.
      final next = p.getInt(_nextSceneKey) ?? 0;
      _scene = next % _shownScenes.length;
      p.setInt(_nextSceneKey, next + 1);
    }
    setState(() => _step = intro ? _Step.intro : _Step.app);
  }

  void _toApp() {
    if (mounted) setState(() => _step = _Step.app);
  }

  /// La présentation reste par-dessus l'accueil le temps de s'effacer.
  bool _overlay = true;
  final _introKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.app && !_overlay) return widget.child;
    final intro = MaterialApp(
      key: _introKey,
      debugShowCheckedModeBanner: false,
      theme: kokoonTheme(),
      home: _step == _Step.loading
          ? const ColoredBox(color: _paper)
          : LaunchView(onDone: _toApp, scene: _scene ?? 0),
    );
    if (_step != _Step.app) return intro;
    // L'écran s'ouvre en fondu sur l'accueil.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          widget.child,
          IgnorePointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1, end: 0),
              duration: const Duration(milliseconds: 450),
              onEnd: () {
                if (mounted) setState(() => _overlay = false);
              },
              builder: (context, v, child) => Opacity(opacity: v, child: child),
              child: intro,
            ),
          ),
        ],
      ),
    );
  }
}

const _paper = Color(0xFFF5F8FB);

/// Logo Kokoon (icône de l'appli) : stéthoscope en forme de cœur, sur sa
/// tuile crème. Le même dessin que l'icône du téléphone.
class KokoonLogo extends StatelessWidget {
  const KokoonLogo({super.key, this.size = 64, this.tile = true});
  final double size;

  /// Avec la tuile crème arrondie (comme l'icône), sinon le dessin seul.
  final bool tile;

  static const _art =
      '<g fill="none" stroke="#4A6638" stroke-width="27" '
      'stroke-linecap="round" stroke-linejoin="round">'
      '<path d="M190 152C156 122 110 146 110 194C110 242 160 274 208 312'
      'C256 274 306 242 306 194C306 146 260 122 226 152"/>'
      '<path d="M208 312V336C208 414 354 414 354 336V318"/></g>'
      '<circle cx="354" cy="280" r="43" fill="#B4533C"/>'
      '<circle cx="354" cy="280" r="17" fill="#FDFBF7"/>';

  @override
  Widget build(BuildContext context) {
    final svg = SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">'
      '${tile ? '<rect width="512" height="512" rx="112" fill="#FDFBF7"/>' : ''}'
      '$_art</svg>',
      width: size,
      height: size,
    );
    return Semantics(label: 'Logo Kokoon Bébé', image: true, child: svg);
  }
}

/// Qui parle : la famille et ceux qui gardent bébé.
enum _Who {
  maman('Maman', Color(0xFFFFE98A), Color(0xFF6B5500), true),
  papa('Papa', Color(0xFFCFE6FF), Color(0xFF12355B), false),
  mamie('Mamie', Color(0xFFF8D2E0), Color(0xFF7A2E4A), true),
  nounou('Nounou', Color(0xFFD3EFD9), Color(0xFF1F5E34), false);

  const _Who(this.label, this.bg, this.ink, this.left);
  final String label;
  final Color bg;
  final Color ink;

  /// Bulle à gauche (sinon à droite).
  final bool left;
}

class _Scene {
  const _Scene(this.title, this.lines, this.answer);
  final String title;
  final List<(_Who, String)> lines; // (qui parle, texte)
  final String answer;
}

const _scenes = [
  _Scene(
    'Avant le RDV',
    [
      (_Who.maman, 'Le RDV du 4e mois, c’est samedi. Tu as des questions ?'),
      (_Who.papa, 'Plein ! Mais je ne m’en souviens plus…'),
      (_Who.mamie, 'Demandez-lui pour ses petits boutons !'),
      (_Who.nounou, 'Il dort mal à la sieste, vous lui direz ?'),
      (_Who.maman, 'Le patch du vaccin, on le pose quand ?'),
    ],
    'Vos questions sont notées au fil de l’eau, et la veille je rappelle le patch, le vaccin au frigo et le carnet.',
  ),
  _Scene(
    'Pendant le RDV',
    [
      (_Who.papa, 'Je travaille samedi, je ne pourrai pas venir.'),
      (_Who.maman, 'Je vais oublier la moitié de ce qu’il dit…'),
      (_Who.nounou, 'Pensez à demander pour le biberon de midi.'),
      (_Who.mamie, 'Tu m’appelles en sortant ?'),
      (_Who.papa, 'Il parle vite, tu pourras noter ?'),
    ],
    'Les questions défilent au cabinet, la consultation est enregistrée avec l’accord du médecin, Papa suit en direct.',
  ),
  _Scene(
    'Après le RDV',
    [
      (_Who.maman, 'Le sirop, c’était 2 ou 3 fois par jour ?'),
      (_Who.nounou, 'Et celui de midi, c’est moi qui le donne ?'),
      (_Who.papa, 'L’ordonnance est quelque part dans mon sac…'),
      (_Who.mamie, 'Il revient le voir quand ?'),
      (_Who.maman, 'Qui a gardé le compte-rendu ?'),
    ],
    'Compte-rendu à valider, ordonnance photographiée, prises réparties : une prise cochée l’est pour tout le monde.',
  ),
];

/// Durée d'un moment à l'écran. La chorégraphie est écrite sur 7 s et
/// jouée en accéléré pour rester dynamique.
const _sceneSeconds = 4.5;

/// Moments joués : Avant / Pendant / Après le RDV (choix d'Elodie, 24/12).
List<_Scene> get _shownScenes => _scenes;

/// Le logo se dessine pendant ce temps, avant le premier moment.
const _logoSeconds = 1.6;
const _choreoSeconds = 7.0;

/// Présentation : les questions des parents en post-it qui arrivent à gauche
/// (Maman) et à droite (Papa), puis s'envolent ; Kokoon répond.
class IntroView extends StatefulWidget {
  const IntroView({
    super.key,
    required this.onDone,
    this.tapToSkip = false,
    this.onlyScene,
    this.drawLogo = false,
  });
  final VoidCallback onDone;

  /// À l'ouverture : le logo se dessine au centre puis monte dans l'en-tête.
  final bool drawLogo;

  /// Ne joue que ce moment (ouvertures suivantes), sinon les trois.
  final int? onlyScene;

  /// Un toucher n'importe où ferme la présentation.
  final bool tapToSkip;
  @override
  State<IntroView> createState() => _IntroViewState();
}

class _IntroViewState extends State<IntroView>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds:
          (((widget.onlyScene == null ? _shownScenes.length : 1) * _sec +
                      _lead) *
                  1000)
              .round(),
    ),
  );

  /// À l'ouverture, une étape courte ; dans les Réglages, le rythme normal.
  double get _sec => widget.drawLogo ? 4.0 : _sceneSeconds;

  double get _lead => widget.drawLogo ? _logoSeconds : 0;

  @override
  void initState() {
    super.initState();
    if (widget.tapToSkip) {
      // À l'ouverture : un seul passage, puis le menu.
      _c.forward().whenComplete(() {
        if (mounted && _c.isCompleted) widget.onDone();
      });
    } else {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FB),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.tapToSkip ? widget.onDone : null,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final only = widget.onlyScene;
              final count = only == null ? _shownScenes.length : 1;
              final total = count * _sec + _lead;
              final elapsed = reduce ? _lead + _sec / 2 : _c.value * total;
              final now = math.max(0.0, elapsed - _lead);
              // L'en-tête et le bas apparaissent pendant que le logo monte.
              final page = widget.drawLogo && !reduce
                  ? ((elapsed - 1.2) / 0.35).clamp(0.0, 1.0)
                  : 1.0;
              final k = (now ~/ _sec).clamp(0, count - 1);
              final si = only ?? k;
              // À l'ouverture, les post-it sortent de derrière le logo.
              final burst = widget.drawLogo && !reduce;

              final local = now - k * _sec;
              final content = Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (!widget.drawLogo) ...[
                          const KokoonLogo(size: 32),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text('Kokoon Bébé', style: _brand),
                          ),
                        ] else
                          const Spacer(),
                        TextButton(
                          onPressed: widget.onDone,
                          child: const Text(
                            'Passer',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              color: Color(0xFF0B5C59),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.drawLogo) ...[
                      SizedBox(key: _slot, height: _small),
                      const SizedBox(height: 10),
                      SizedBox(height: 40, child: _moment(si, page)),
                    ],
                    const SizedBox(height: 8),
                    Expanded(
                      key: _stageKey,
                      child: _stage(
                        _shownScenes[si],
                        local * _choreoSeconds / _sec,
                        reduce,
                        burst ? _burstOrigin(context) : null,
                      ),
                    ),
                    if (widget.tapToSkip)
                      Opacity(
                        opacity: page,
                        child: const Padding(
                          padding: EdgeInsets.only(bottom: 4),
                          child: Text(
                            'Touchez l’écran pour passer',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0B5C59),
                            ),
                          ),
                        ),
                      ),
                    Opacity(
                      opacity: page,
                      child: const Text(
                        'Kokoon organise et vous oriente, sans remplacer votre pédiatre. Urgence : 15.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: Color(0xFF4B5D73),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Opacity(
                      opacity: page,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF12355B),
                        ),
                        onPressed: widget.onDone,
                        child: const Text('Commencer'),
                      ),
                    ),
                  ],
                ),
              );
              if (!widget.drawLogo || reduce) return content;
              return Stack(
                key: _root,
                fit: StackFit.expand,
                children: [
                  content,
                  // Le logo reste au-dessus : les post-it sortent de derrière.
                  _drawnLogo(context, elapsed),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Le logo se dessine (cœur, tube, pavillon), bat une fois, puis monte
  /// à sa place dans l'en-tête.
  static const _big = 200.0;

  /// Repère commun : la page entière qui porte le logo dessiné.
  final _root = GlobalKey();

  RenderBox? get _rootBox {
    final b = _root.currentContext?.findRenderObject();
    return b is RenderBox && b.hasSize ? b : null;
  }

  /// Position d'un élément de la page dans ce repère.
  Rect? _rectIn(GlobalKey key) {
    final root = _rootBox;
    final b = key.currentContext?.findRenderObject();
    if (root == null || b is! RenderBox || !b.hasSize) return null;
    return b.localToGlobal(Offset.zero, ancestor: root) & b.size;
  }

  /// Centre du logo pendant qu'il se dessine.
  Offset _logoCenter(BuildContext context) {
    final size = _rootBox?.size ?? MediaQuery.sizeOf(context);
    return Offset(size.width / 2, size.height * 0.4);
  }

  final _stageKey = GlobalKey();
  final _slot = GlobalKey();
  static const _small = 92.0;

  /// Place du logo une fois posé : en haut, au centre.
  Rect _slotRect(BuildContext context) {
    final slot = _rectIn(_slot);
    if (slot != null) {
      return Rect.fromCenter(
        center: slot.center,
        width: _small,
        height: _small,
      );
    }
    final w = MediaQuery.sizeOf(context).width;
    return Rect.fromCenter(
      center: Offset(w / 2, 58 + _small / 2),
      width: _small,
      height: _small,
    );
  }

  /// Frise Avant / Pendant / Après le RDV : l'étape en cours s'allume.
  Widget _moment(int si, double page) {
    final list = _shownScenes;
    const navy = Color(0xFF12355B);
    // Frise : les trois étapes, l'étape en cours allumée.
    return Opacity(
      opacity: page,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0)
                Container(width: 14, height: 2, color: const Color(0xFFC9D6E4)),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: i == si ? navy : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: i == si ? navy : const Color(0xFFC9D6E4),
                  ),
                ),
                child: Text(
                  list[i].title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: i == si ? Colors.white : const Color(0xFF4B5D73),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Point d'où sortent les post-it (le logo), dans la zone des post-it.
  Offset? _burstOrigin(BuildContext context) {
    final stage = _rectIn(_stageKey);
    if (stage == null) return null;
    return _slotRect(context).center - stage.topLeft;
  }

  Widget _drawnLogo(BuildContext context, double t) {
    final start = Rect.fromCenter(
      center: _logoCenter(context),
      width: _big,
      height: _big,
    );
    final end = _slotRect(context);
    final move = Curves.easeInOutCubic.transform(
      ((t - 1.2) / 0.4).clamp(0.0, 1.0),
    );
    final r = Rect.lerp(start, end, move)!;
    return Positioned.fromRect(
      rect: r,
      child: IgnorePointer(
        child: CustomPaint(painter: _LogoDrawPainter(math.min(t, 1.6))),
      ),
    );
  }

  Widget _stage(_Scene s, double t, bool reduce, [Offset? origin]) {
    return LayoutBuilder(
      builder: (context, box) {
        final n = s.lines.length;
        final last = math.max(44.0, box.maxHeight * 0.55);
        final noteTop = [
          for (var i = 0; i < n; i++) 12 + (last - 12) * i / math.max(1, n - 1),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, (who, text)) in s.lines.indexed)
              _note(i, who, text, t, noteTop[i], box.maxWidth, reduce, origin),
            // À l'ouverture : l'étape et ses questions, sans la réponse.
            if (!widget.drawLogo) _kokoon(s, t, reduce),
          ],
        );
      },
    );
  }

  Widget _note(
    int i,
    _Who who,
    String text,
    double t,
    double top,
    double width,
    bool reduce,
    Offset? origin,
  ) {
    final mum = who.left;
    final start = i * 0.45;
    // Maman à gauche, Papa à droite, sans se cacher l’un l’autre.
    final w = math.min(210.0, width * 0.495);
    final side = mum ? 1.0 : -1.0;
    final rot =
        (mum ? [-4.0, -2.0, -5.0, -3.0, -1.5] : [3.0, 5.0, 2.0, 4.0, 1.5])[i %
            5] *
        math.pi /
        180;
    var opacity = 1.0, dx = 0.0, dy = 0.0, scale = 1.0, angle = rot;
    if (!reduce) {
      final local = t - start;
      if (local < 0) {
        opacity = 0;
      } else if (local < 0.55) {
        final k = Curves.easeOutBack.transform(local / 0.55);
        opacity = (local / 0.3).clamp(0, 1);
        if (origin != null) {
          // Le post-it jaillit du logo et file à sa place.
          final home = Offset(mum ? w / 2 : width - w / 2, top + 45);
          final from = origin - home;
          dx = from.dx * (1 - k);
          dy = from.dy * (1 - k);
          scale = 0.15 + 0.85 * k;
        } else {
          dx = -side * 90 * (1 - k);
          scale = 0.5 + 0.5 * k;
        }
        angle = rot * k;
      } else if (!widget.drawLogo && t > 5.2 + i * 0.08) {
        final k = Curves.easeIn.transform(
          ((t - 5.2 - i * 0.08) / 0.9).clamp(0, 1),
        );
        opacity = 1 - k;
        dx = -side * 150 * k;
        dy = -140 * k;
        angle = rot * (1 + 5 * k);
      }
    }
    return Positioned(
      top: top,
      left: mum ? 0 : null,
      right: mum ? null : 0,
      width: w,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.rotate(
            angle: angle,
            child: Transform.scale(
              scale: scale,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    decoration: BoxDecoration(
                      color: who.bg,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(3),
                        topRight: Radius.circular(3),
                        bottomLeft: Radius.circular(3),
                        bottomRight: Radius.circular(18),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x290F2540),
                          blurRadius: 22,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          who.label.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: who.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          text,
                          style: const TextStyle(
                            fontFamily: 'Caveat',
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            height: 1.12,
                            color: Color(0xFF0F2540),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: -9,
                    left: w / 2 - 34,
                    child: Transform.rotate(
                      angle: -3 * math.pi / 180,
                      child: Container(
                        width: 68,
                        height: 20,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kokoon(_Scene s, double t, bool reduce) {
    var opacity = 1.0, dy = 0.0;
    if (!reduce) {
      final local = t - 2.5;
      if (local < 0) {
        opacity = 0;
      } else if (local < 0.5) {
        final k = Curves.easeOutBack.transform(local / 0.5);
        opacity = (local / 0.3).clamp(0, 1);
        dy = 40 * (1 - k);
      } else if (local > 3.75) {
        final k = ((local - 3.75) / 0.6).clamp(0.0, 1.0);
        opacity = 1 - k;
        dy = -30 * k;
      }
    }
    return Positioned(
      left: 0,
      right: 0,
      bottom: 6,
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, dy),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFF0E6E6B), width: 2),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2E0E6E6B),
                  blurRadius: 26,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const KokoonLogo(size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(
                          text: 'Kokoon s’en occupe. ',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0B5C59),
                          ),
                        ),
                        TextSpan(text: s.answer),
                      ],
                    ),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.5,
                      height: 1.45,
                      color: Color(0xFF0F2540),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _brand = TextStyle(
  fontFamily: 'Inter',
  fontSize: 15,
  fontWeight: FontWeight.w700,
  color: Color(0xFF0F2540),
);

/// Le logo qui se dessine, en secondes depuis l'ouverture ([t]).
class _LogoDrawPainter extends CustomPainter {
  _LogoDrawPainter(this.t);
  final double t;

  static final _halves = [
    Path()
      ..moveTo(190, 152)
      ..cubicTo(156, 122, 110, 146, 110, 194)
      ..cubicTo(110, 242, 160, 274, 208, 312),
    Path()
      ..moveTo(226, 152)
      ..cubicTo(260, 122, 306, 146, 306, 194)
      ..cubicTo(306, 242, 256, 274, 208, 312),
  ];
  static final _tube = Path()
    ..moveTo(208, 312)
    ..lineTo(208, 336)
    ..cubicTo(208, 414, 354, 414, 354, 336)
    ..lineTo(354, 318);

  static Path _part(Path p, double k) {
    final out = Path();
    for (final m in p.computeMetrics()) {
      out.addPath(m.extractPath(0, m.length * k), Offset.zero);
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512);
    // Un battement de cœur une fois dessiné.
    final beat = t < 0.9 || t > 1.2
        ? 1.0
        : 1 + 0.12 * math.sin((t - 0.9) / 0.3 * math.pi);
    canvas.translate(247, 266);
    canvas.scale(beat);
    canvas.translate(-247, -266);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 27
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF4A6638);
    final heart = Curves.easeOut.transform((t / 0.45).clamp(0.0, 1.0));
    for (final h in _halves) {
      if (heart > 0) canvas.drawPath(_part(h, heart), stroke);
    }
    final tube = Curves.easeOut.transform(((t - 0.4) / 0.3).clamp(0.0, 1.0));
    if (tube > 0) canvas.drawPath(_part(_tube, tube), stroke);
    final bell = Curves.elasticOut.transform(((t - 0.8) / 0.4).clamp(0.0, 1.0));
    if (bell > 0) {
      canvas.drawCircle(
        const Offset(354, 280),
        30 * bell,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 26 * bell
          ..color = const Color(0xFFB4533C),
      );
    }
  }

  @override
  bool shouldRepaint(_LogoDrawPainter old) => old.t != t;
}

/// Variante d'affichage de l'étape, à comparer (simulations X, Y, Z).
/// Version à comparer : P1/P2 (post-it), D1/D2 (discussion).
const _version = String.fromEnvironment('OPENING', defaultValue: 'P1');
const _chat = _version == 'D1' || _version == 'D2';

/// Post-it 2 et Discussion 2 : Avant, Pendant puis Après dans la même
/// ouverture, chacune avec ses questions.
const _cycle = _version == 'P2' || _version == 'D2';
const _stepFrom = 1.5, _stepDur = 2.0;

/// Étape : P = aucune, Q = discrète, R = pastille.
const _stepStyle = _version == 'P2'
    ? 'Q'
    : _version == 'D2'
    ? 'R'
    : 'P';

/// Ouverture : le logo se dessine au milieu, puis les questions en sortent
/// une à une, comme une discussion (haut gauche, haut droite, bas gauche,
/// bas droite). L'étape (Avant / Pendant / Après le RDV) est rappelée.
class LaunchView extends StatefulWidget {
  const LaunchView({super.key, required this.onDone, this.scene = 0});
  final VoidCallback onDone;
  final int scene;
  @override
  State<LaunchView> createState() => _LaunchViewState();
}

class _LaunchViewState extends State<LaunchView>
    with SingleTickerProviderStateMixin {
  static const _total = _cycle
      ? _stepFrom + 3 * _stepDur + 0.4
      : _chat
      ? 5.8
      : 5.0;
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_total * 1000).round()),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted && _c.isCompleted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Début de sortie de chaque question (secondes).
  static double _start(int i) => 1.3 + i * (_cycle ? 0.4 : 0.45);

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    final first = widget.scene % _scenes.length;
    return Scaffold(
      backgroundColor: _paper,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onDone,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final t = reduce ? _total : _c.value * _total;
              // Étape en cours, et temps des questions de cette étape.
              var scene = _scenes[first];
              var q = t;
              var fade = 1.0;
              if (_cycle) {
                final step = ((t - _stepFrom) / _stepDur).floor().clamp(0, 2);
                final local = t - _stepFrom - step * _stepDur;
                scene = _scenes[step];
                q = (_chat ? 1.6 : 1.3) + local;
                if (step < 2) {
                  fade = 1 - ((local - (_stepDur - 0.3)) / 0.3).clamp(0.0, 1.0);
                }
                if (reduce) q = 9;
              }
              // Tout s'efface à la fin, puis l'accueil apparaît.
              final out = reduce
                  ? 1.0
                  : 1 - ((t - (_total - 0.6)) / 0.6).clamp(0.0, 1.0);
              final page = reduce ? 1.0 : ((t - 1.0) / 0.4).clamp(0.0, 1.0);
              return Opacity(
                opacity: out,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Spacer(),
                          TextButton(
                            onPressed: widget.onDone,
                            child: const Text(
                              'Passer',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: Color(0xFF0B5C59),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: _chat
                            ? _discussion(scene, t, q, fade, reduce)
                            : _arena(scene, t, q, fade, reduce),
                      ),
                      Opacity(
                        opacity: page,
                        child: const Text(
                          'Touchez l’écran pour passer · Kokoon vous oriente, '
                          'sans remplacer votre pédiatre. Urgence : 15.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            color: Color(0xFF4B5D73),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static const _navy = Color(0xFF12355B);

  /// Places des post-it, en fractions de la page (coin haut gauche).
  static const _spots = [
    Offset(0.00, 0.03),
    Offset(0.50, 0.11),
    Offset(0.04, 0.62),
    Offset(0.52, 0.70),
    Offset(0.16, 0.83),
  ];

  Widget _arena(_Scene scene, double t, double q, double fade, bool reduce) =>
      LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final logo = math.min(140.0, h * 0.2);
          final c = Offset(w / 2, h * 0.45);
          final nw = math.min(184.0, w * 0.48);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, (who, text))
                  in scene.lines.take(_cycle ? 3 : 5).indexed)
                if (i < _spots.length)
                  _flying(
                    i,
                    who,
                    text,
                    q,
                    reduce,
                    Offset(
                      math.min(_spots[i].dx * w, w - nw),
                      _spots[i].dy * h,
                    ),
                    c,
                    nw,
                    fade,
                  ),
              if (_stepStyle != 'P')
                Positioned(
                  left: 0,
                  right: 0,
                  top: c.dy + logo / 2 + 4,
                  child: Center(child: _pill(scene, q, reduce)),
                ),
              // Le logo par-dessus : les questions sortent de derrière lui.
              Positioned.fromRect(
                rect: Rect.fromCenter(center: c, width: logo, height: logo),
                child: CustomPaint(
                  painter: _LogoDrawPainter(reduce ? 2 : math.min(t, 1.6)),
                ),
              ),
            ],
          );
        },
      );

  /// Version discussion : le logo se dessine, monte en haut, et Maman et
  /// Papa échangent en bulles, comme dans une messagerie.
  Widget _discussion(
    _Scene scene,
    double t,
    double q,
    double fade,
    bool reduce,
  ) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      final big = math.min(150.0, h * 0.22);
      const small = 76.0;
      final move = reduce
          ? 1.0
          : Curves.easeInOutCubic.transform(((t - 1.2) / 0.4).clamp(0.0, 1.0));
      final logoRect = Rect.lerp(
        Rect.fromCenter(
          center: Offset(w / 2, h * 0.42),
          width: big,
          height: big,
        ),
        Rect.fromCenter(
          center: const Offset(0, small / 2 + 4) + Offset(w / 2, 0),
          width: small,
          height: small,
        ),
        move,
      )!;
      final pill = _stepStyle == 'R' ? 44.0 : 0.0;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: logoRect,
            child: CustomPaint(
              painter: _LogoDrawPainter(reduce ? 2 : math.min(t, 1.6)),
            ),
          ),
          if (_stepStyle == 'R')
            Positioned(
              left: 0,
              right: 0,
              top: small + 10,
              child: Center(child: _pill(scene, q, reduce)),
            ),
          Positioned(
            left: 0,
            right: 0,
            top: small + 18 + pill,
            child: Column(
              children: [
                for (final (i, (who, text))
                    in scene.lines.take(_cycle ? 3 : 5).indexed)
                  _bubble(i, who, text, q, fade, reduce, w),
              ],
            ),
          ),
        ],
      );
    },
  );

  Widget _bubble(
    int i,
    _Who who,
    String text,
    double t,
    double fade,
    bool reduce,
    double w,
  ) {
    final mum = who.left;
    final local = t - (1.6 + i * (_cycle ? 0.4 : 0.5));
    final k = reduce
        ? 1.0
        : local <= 0
        ? 0.0
        : Curves.easeOutCubic.transform((local / 0.35).clamp(0.0, 1.0));
    return Opacity(
      opacity: k * fade,
      child: Transform.translate(
        offset: Offset(0, 24 * (1 - k)),
        child: Align(
          alignment: mum ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            constraints: BoxConstraints(maxWidth: w * 0.78),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
            decoration: BoxDecoration(
              color: who.bg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mum ? 4 : 18),
                bottomRight: Radius.circular(mum ? 18 : 4),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A0F2540),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  who.label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: who.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15.5,
                    height: 1.3,
                    color: Color(0xFF0F2540),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(_Scene scene, double t, bool reduce) {
    final k = reduce
        ? 1.0
        : Curves.easeOutBack.transform(((t - 1.0) / 0.4).clamp(0.0, 1.0));
    if (_stepStyle == 'Q') {
      // Discret : l'étape en petit, sous le logo.
      return Opacity(
        opacity: k.clamp(0.0, 1.0),
        child: Text(
          scene.title,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF4B5D73),
            letterSpacing: 0.2,
          ),
        ),
      );
    }
    return Opacity(
      opacity: k.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, -30 * (1 - k)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            scene.title,
            style: const TextStyle(
              fontFamily: 'Inter',
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  /// Une question qui sort de derrière le logo et file à sa place.
  Widget _flying(
    int i,
    _Who who,
    String text,
    double t,
    bool reduce,
    Offset at,
    Offset c,
    double nw,
    double fade,
  ) {
    final local = t - _start(i);
    final k = reduce
        ? 1.0
        : local <= 0
        ? 0.0
        : Curves.easeOutBack.transform((local / 0.5).clamp(0.0, 1.0));
    if (k == 0) return const SizedBox.shrink();
    final rot = [-5.0, 4.0, -3.0, 5.0, -2.0][i % 5] * math.pi / 180;
    final home = at + Offset(nw / 2, 50);
    final from = (c - home) * (1 - k);
    return Positioned(
      left: at.dx,
      top: at.dy,
      width: nw,
      child: Opacity(
        opacity: k.clamp(0.0, 1.0) * fade,
        child: Transform.translate(
          offset: from,
          child: Transform.scale(
            scale: 0.15 + 0.85 * k,
            child: Transform.rotate(
              angle: rot * k,
              child: _PostIt(who: who, text: text),
            ),
          ),
        ),
      ),
    );
  }
}

/// Post-it Maman (jaune) ou Papa (bleu).
class _PostIt extends StatelessWidget {
  const _PostIt({required this.who, required this.text});
  final _Who who;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
    decoration: BoxDecoration(
      color: who.bg,
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(3),
        topRight: Radius.circular(3),
        bottomLeft: Radius.circular(3),
        bottomRight: Radius.circular(18),
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x290F2540),
          blurRadius: 22,
          offset: Offset(0, 10),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          who.label.toUpperCase(),
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: who.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: const TextStyle(
            fontFamily: 'Caveat',
            fontSize: 21,
            fontWeight: FontWeight.w700,
            height: 1.12,
            color: Color(0xFF0F2540),
          ),
        ),
      ],
    ),
  );
}
