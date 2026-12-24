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

  static const _seenAllKey = 'intro_seen_all';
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
      // 1re ouverture : les 5 moments. Ensuite, un seul moment par
      // ouverture, à tour de rôle : la présentation reste, en quelques
      // secondes.
      if (p.getBool(_seenAllKey) ?? false) {
        final next = p.getInt(_nextSceneKey) ?? 0;
        _scene = next % _scenes.length;
        p.setInt(_nextSceneKey, next + 1);
      } else {
        p.setBool(_seenAllKey, true);
      }
    }
    setState(() => _step = intro ? _Step.intro : _Step.app);
  }

  void _toApp() {
    if (mounted) setState(() => _step = _Step.app);
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.app) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: kokoonTheme(),
      home: _step == _Step.loading
          ? const ColoredBox(color: _paper)
          : IntroView(
              onDone: _toApp,
              tapToSkip: true,
              onlyScene: _scene,
              drawLogo: true,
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

class _Scene {
  const _Scene(this.title, this.lines, this.answer);
  final String title;
  final List<(bool, String)> lines; // (Maman ?, texte)
  final String answer;
}

const _scenes = [
  _Scene(
    'AVANT LE RDV',
    [
      (true, 'Le RDV du 4e mois, c’est samedi. Tu as des questions ?'),
      (false, 'Plein ! Mais je ne m’en souviens plus…'),
      (true, 'Le patch du vaccin, on le pose quand ?'),
      (false, 'On prend le carnet de santé ?'),
      (true, 'Et ses nuits agitées, on en parle ?'),
    ],
    'Vos questions sont notées au fil de l’eau, et la veille je rappelle le patch, le vaccin au frigo et le carnet.',
  ),
  _Scene(
    'LE JOUR DU RDV',
    [
      (false, 'Je travaille samedi, je ne pourrai pas venir.'),
      (true, 'Je vais oublier la moitié de ce qu’il dit…'),
      (false, 'Tu me diras ce qu’il pense de ses nuits ?'),
      (true, 'Il parle vite, je n’ai pas le temps de noter.'),
      (false, 'Demande-lui pour la crèche !'),
    ],
    'Les questions défilent au cabinet, la consultation est enregistrée avec l’accord du médecin, Papa suit en direct.',
  ),
  _Scene(
    'APRÈS LE RDV',
    [
      (true, 'Le sirop, c’était 2 ou 3 fois par jour ?'),
      (false, 'Et celui de midi, c’est la nounou ?'),
      (true, 'L’ordonnance est quelque part dans mon sac…'),
      (false, 'On revient dans combien de temps ?'),
      (true, 'Je dois tout réexpliquer à la nounou…'),
    ],
    'Compte-rendu à valider, ordonnance photographiée, prises réparties : une prise cochée l’est pour tout le monde.',
  ),
  _Scene(
    'IL GRANDIT',
    [
      (false, 'Il a assez grossi ce mois-ci, tu crois ?'),
      (true, 'Trois réveils par nuit… c’est normal ?'),
      (false, 'La diversification, on commence quand ?'),
      (true, 'Il tient assis, c’est quand d’habitude ?'),
      (false, 'Le prochain vaccin, c’est quand ?'),
    ],
    'La courbe se met à jour à chaque pesée, et je garde ces questions pour le pédiatre au prochain RDV.',
  ),
  _Scene(
    'UN SOIR D’INQUIÉTUDE',
    [
      (true, '38,5 °C… il est tout chaud.'),
      (false, 'On appelle qui à 23 h ? Le 15 ?'),
      (true, 'C’est quoi déjà, son poids exact ?'),
      (false, 'Il a eu son traitement ce matin ?'),
      (true, 'Où est sa carte Vitale ?'),
    ],
    'Je ne donne pas d’avis médical : SOS appelle le 15 en un geste, avec sa fiche à lire (âge, poids, allergies).',
  ),
];

/// Durée d'un moment à l'écran. La chorégraphie est écrite sur 7 s et
/// jouée en accéléré pour rester dynamique.
const _sceneSeconds = 6.0;

/// Le logo se dessine pendant ce temps, avant le premier moment.
const _logoSeconds = 1.5;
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

  /// Ne joue que ce moment (ouvertures suivantes), sinon les cinq.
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
          (((widget.onlyScene == null ? _scenes.length : 1) * _sceneSeconds +
                      _lead) *
                  1000)
              .round(),
    ),
  );

  double get _lead => widget.drawLogo ? _logoSeconds : 0;
  final _headerLogo = GlobalKey();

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
              final count = only == null ? _scenes.length : 1;
              final total = count * _sceneSeconds + _lead;
              final elapsed = reduce
                  ? _lead + _sceneSeconds / 2
                  : _c.value * total;
              final now = math.max(0.0, elapsed - _lead);
              // Pendant que le logo se dessine, le reste de la page attend.
              final page = widget.drawLogo && !reduce
                  ? ((elapsed - 1.45) / 0.4).clamp(0.0, 1.0)
                  : 1.0;
              final k = (now ~/ _sceneSeconds).clamp(0, count - 1);
              final si = only ?? k;
              final local = now - k * _sceneSeconds;
              final content = CustomPaint(
                painter: _DotsPainter(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Opacity(
                            opacity:
                                widget.drawLogo && !reduce && elapsed < 1.85
                                ? 0
                                : 1,
                            child: KokoonLogo(key: _headerLogo, size: 32),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text('Kokoon Bébé', style: _brand),
                          ),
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
                      const SizedBox(height: 12),
                      const Text(
                        'Être parent, c’est mille questions.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: Color(0xFF0F2540),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (var i = 0; i < _scenes.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  minHeight: 5,
                                  value: i < si && only == null
                                      ? 1
                                      : i != si
                                      ? 0
                                      : (local / _sceneSeconds).clamp(0, 1),
                                  backgroundColor: const Color(0xFFD5DEE8),
                                  color: const Color(0xFF0E6E6B),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: _stage(
                          _scenes[si],
                          local * _choreoSeconds / _sceneSeconds,
                          reduce,
                        ),
                      ),
                      if (widget.tapToSkip)
                        const Padding(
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
                      const Text(
                        'Kokoon organise et vous oriente, sans remplacer votre pédiatre. Urgence : 15.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.5,
                          color: Color(0xFF4B5D73),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF12355B),
                        ),
                        onPressed: widget.onDone,
                        child: const Text('Commencer'),
                      ),
                    ],
                  ),
                ),
              );
              if (!widget.drawLogo || reduce) return content;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(opacity: page, child: content),
                  if (elapsed < 1.9) _drawnLogo(context, elapsed),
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
  Widget _drawnLogo(BuildContext context, double t) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    const big = 200.0;
    final start = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42 - pad.top),
      width: big,
      height: big,
    );
    final box = _headerLogo.currentContext?.findRenderObject();
    final end = box is RenderBox && box.hasSize
        ? (box.localToGlobal(Offset.zero) - Offset(0, pad.top)) & box.size
        : Rect.fromLTWH(22, 18, 32, 32);
    final move = Curves.easeInOutCubic.transform(
      ((t - 1.45) / 0.4).clamp(0.0, 1.0),
    );
    final r = Rect.lerp(start, end, move)!;
    return Positioned.fromRect(
      rect: r,
      child: IgnorePointer(
        child: CustomPaint(painter: _LogoDrawPainter(t, tile: move)),
      ),
    );
  }

  Widget _stage(_Scene s, double t, bool reduce) {
    double fadeIn(double start) => ((t - start) / 0.35).clamp(0, 1);
    return LayoutBuilder(
      builder: (context, box) {
        final n = s.lines.length;
        final last = math.max(44.0, box.maxHeight * 0.55);
        final noteTop = [
          for (var i = 0; i < n; i++) 40 + (last - 40) * i / math.max(1, n - 1),
        ];
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Opacity(
                opacity: reduce ? 1 : (fadeIn(0) * (t < 6.5 ? 1 : 0)),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF12355B),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    s.title,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
            for (final (i, (mum, text)) in s.lines.indexed)
              _note(i, mum, text, t, noteTop[i], box.maxWidth, reduce),
            _kokoon(s.answer, t, reduce),
          ],
        );
      },
    );
  }

  Widget _note(
    int i,
    bool mum,
    String text,
    double t,
    double top,
    double width,
    bool reduce,
  ) {
    final start = i * 0.45;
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
        dx = -side * 90 * (1 - k);
        scale = 0.5 + 0.5 * k;
        angle = rot * k;
      } else if (t > 5.2 + i * 0.08) {
        final k = Curves.easeIn.transform(
          ((t - 5.2 - i * 0.08) / 0.9).clamp(0, 1),
        );
        opacity = 1 - k;
        dx = -side * 150 * k;
        dy = -140 * k;
        angle = rot * (1 + 5 * k);
      }
    }
    // Maman à gauche, Papa à droite, sans se cacher l’un l’autre.
    final w = math.min(210.0, width * 0.495);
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
                      color: mum
                          ? const Color(0xFFFFE98A)
                          : const Color(0xFFCFE6FF),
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
                          mum ? 'MAMAN' : 'PAPA',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: mum
                                ? const Color(0xFF6B5500)
                                : const Color(0xFF12355B),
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

  Widget _kokoon(String answer, double t, bool reduce) {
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
                        TextSpan(text: answer),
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
  _LogoDrawPainter(this.t, {this.tile = 0});
  final double t;

  /// Apparition de la tuile crème (0 à 1) quand le logo arrive en haut.
  final double tile;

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
    if (tile > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 512, 512),
          const Radius.circular(112),
        ),
        Paint()..color = const Color(0xFFFDFBF7).withValues(alpha: tile),
      );
    }
    // Un battement de cœur une fois dessiné.
    final beat = t < 1.1 || t > 1.45
        ? 1.0
        : 1 + 0.12 * math.sin((t - 1.1) / 0.35 * math.pi);
    canvas.translate(247, 266);
    canvas.scale(beat);
    canvas.translate(-247, -266);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 27
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF4A6638);
    final heart = Curves.easeOut.transform((t / 0.55).clamp(0.0, 1.0));
    for (final h in _halves) {
      if (heart > 0) canvas.drawPath(_part(h, heart), stroke);
    }
    final tube = Curves.easeOut.transform(((t - 0.5) / 0.35).clamp(0.0, 1.0));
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
  bool shouldRepaint(_LogoDrawPainter old) => old.t != t || old.tile != tile;
}

class _DotsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFFD5DEE8);
    for (var y = 11.0; y < size.height; y += 22) {
      for (var x = 11.0; x < size.width; x += 22) {
        canvas.drawCircle(Offset(x, y), 1.2, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => false;
}
