import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme.dart';

/// Présentation jouée à chaque ouverture (réglable dans Réglages > Apparence).
const introAtLaunchKey = 'welcome:introAtLaunch';

/// À chaque ouverture : logo animé, puis la présentation en post-it, puis
/// l'app. Un toucher sur l'écran passe directement au menu.
class WelcomeGate extends StatefulWidget {
  const WelcomeGate({super.key, required this.child});
  final Widget child;
  @override
  State<WelcomeGate> createState() => _WelcomeGateState();
}

enum _Step { splash, intro, app }

class _WelcomeGateState extends State<WelcomeGate> {
  _Step _step = _Step.splash;
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => _prefs = p);
  }

  /// Moment montré à cette ouverture (null : toute la présentation).
  int? _scene;

  void _afterSplash() {
    if (!mounted || _step != _Step.splash) return;
    final p = _prefs;
    final intro = p?.getBool(introAtLaunchKey) ?? true;
    if (intro && p != null) {
      // 1re ouverture : les 5 moments. Ensuite, un seul moment par
      // ouverture, à tour de rôle : la présentation reste, en 5 secondes.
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

  static const _seenAllKey = 'intro_seen_all';
  static const _nextSceneKey = 'intro_next_scene';

  void _toApp() {
    if (mounted) setState(() => _step = _Step.app);
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.app) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: kokoonTheme(),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        child: _step == _Step.splash
            ? SplashView(
                key: const ValueKey('splash'),
                onDone: _afterSplash,
                onSkip: _toApp,
              )
            : IntroView(
                key: const ValueKey('intro'),
                onDone: _toApp,
                tapToSkip: true,
                onlyScene: _scene,
              ),
      ),
    );
  }
}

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

/// Écran d'ouverture : le logo, des ondes douces, le nom qui monte.
class SplashView extends StatefulWidget {
  const SplashView({super.key, required this.onDone, this.onSkip});
  final VoidCallback onDone;

  /// Toucher l'écran : directement au menu (sinon [onDone]).
  final VoidCallback? onSkip;
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(widget.onDone);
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
      backgroundColor: KColors.hero,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _c.stop();
          (widget.onSkip ?? widget.onDone)();
        },
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = reduce ? 1.0 : _c.value;
            final up = Curves.easeOut.transform(
              ((t - 0.25) / 0.35).clamp(0, 1),
            );
            return Stack(
              alignment: Alignment.center,
              fit: StackFit.expand,
              children: [
                if (!reduce)
                  for (var i = 0; i < 3; i++)
                    Builder(
                      builder: (_) {
                        final r = ((t * 1.6 - i * 0.33) % 1 + 1) % 1;
                        return Center(
                          child: Transform.translate(
                            offset: const Offset(0, -78),
                            child: Transform.scale(
                              scale: 0.6 + r * 1.8,
                              child: Container(
                                width: 120,
                                height: 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF7FD1C7)
                                        .withValues(alpha: 0.6 * (1 - r)),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Transform.scale(
                      scale:
                          0.85 +
                          0.15 *
                              Curves.easeOutBack.transform(
                                (t / 0.3).clamp(0, 1),
                              ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(23),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const KokoonLogo(size: 104),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Opacity(
                      opacity: up,
                      child: Transform.translate(
                        offset: Offset(0, 14 * (1 - up)),
                        child: const Column(
                          children: [
                            Text(
                              'Kokoon Bébé',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 10),
                            SizedBox(
                              width: 270,
                              child: Text(
                                'Rendez-vous, carnet de santé et ordonnances de vos enfants, réunis.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: Color(0xFFC9D6E4),
                                  fontSize: 16,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  bottom: 50,
                  left: 0,
                  right: 0,
                  child: Text(
                    textAlign: TextAlign.center,
                    'VOTRE FAMILLE, VOS DONNÉES',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      color: Color(0xFFC9D6E4),
                      fontSize: 12,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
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
    ],
    'Vos questions sont notées au fil de l’eau, et la veille je rappelle le patch, le vaccin au frigo et le carnet.',
  ),
  _Scene(
    'LE JOUR DU RDV',
    [
      (false, 'Je travaille samedi, je ne pourrai pas venir.'),
      (true, 'Je vais oublier la moitié de ce qu’il dit…'),
      (false, 'Tu me diras ce qu’il pense de ses nuits ?'),
    ],
    'Les questions défilent au cabinet, la consultation est enregistrée avec l’accord du médecin, Papa suit en direct.',
  ),
  _Scene(
    'APRÈS LE RDV',
    [
      (true, 'Le sirop, c’était 2 ou 3 fois par jour ?'),
      (false, 'Et celui de midi, c’est la nounou ?'),
      (true, 'L’ordonnance est quelque part dans mon sac…'),
    ],
    'Compte-rendu à valider, ordonnance photographiée, prises réparties : une prise cochée l’est pour tout le monde.',
  ),
  _Scene(
    'IL GRANDIT',
    [
      (false, 'Il a assez grossi ce mois-ci, tu crois ?'),
      (true, 'Trois réveils par nuit… c’est normal ?'),
      (false, 'La diversification, on commence quand ?'),
    ],
    'La courbe se met à jour à chaque pesée, et je garde ces questions pour le pédiatre au prochain RDV.',
  ),
  _Scene(
    'UN SOIR D’INQUIÉTUDE',
    [
      (true, '38,5 °C… il est tout chaud.'),
      (false, 'On appelle qui à 23 h ? Le 15 ?'),
      (true, 'C’est quoi déjà, son poids exact ?'),
    ],
    'Je ne donne pas d’avis médical : SOS appelle le 15 en un geste, avec sa fiche à lire (âge, poids, allergies).',
  ),
];

/// Durée d'un moment à l'écran. La chorégraphie est écrite sur 7 s et
/// jouée en accéléré pour rester dynamique.
const _sceneSeconds = 5.0;
const _choreoSeconds = 7.0;

/// Présentation : les questions des parents en post-it qui arrivent à gauche
/// (Maman) et à droite (Papa), puis s'envolent ; Kokoon répond.
class IntroView extends StatefulWidget {
  const IntroView({
    super.key,
    required this.onDone,
    this.tapToSkip = false,
    this.onlyScene,
  });
  final VoidCallback onDone;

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
          ((widget.onlyScene == null ? _scenes.length : 1) *
                  _sceneSeconds *
                  1000)
              .round(),
    ),
  );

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
              final total = count * _sceneSeconds;
              final now = reduce ? _sceneSeconds / 2 : _c.value * total;
              final k = (now ~/ _sceneSeconds).clamp(0, count - 1);
              final si = only ?? k;
              final local = now - k * _sceneSeconds;
              return CustomPaint(
                painter: _DotsPainter(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const KokoonLogo(size: 32),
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
            },
          ),
        ),
      ),
    );
  }

  Widget _stage(_Scene s, double t, bool reduce) {
    double fadeIn(double start) => ((t - start) / 0.35).clamp(0, 1);
    return LayoutBuilder(
      builder: (context, box) {
        final noteTop = [
          44.0,
          44.0 + box.maxHeight * 0.22,
          44.0 + box.maxHeight * 0.44,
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
    final start = i * 0.75;
    final side = mum ? 1.0 : -1.0;
    final rot = (mum ? [-4.0, -2.0, -5.0] : [3.0, 5.0, 2.0])[i] * math.pi / 180;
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
      } else if (local > 4.2) {
        final k = Curves.easeIn.transform(((local - 4.2) / 0.9).clamp(0, 1));
        opacity = 1 - k;
        dx = -side * 150 * k;
        dy = -140 * k;
        angle = rot * (1 + 5 * k);
      }
    }
    final w = math.min(236.0, width * 0.68);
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
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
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
                            fontSize: 24,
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
      final local = t - 2.4;
      if (local < 0) {
        opacity = 0;
      } else if (local < 0.5) {
        final k = Curves.easeOutBack.transform(local / 0.5);
        opacity = (local / 0.3).clamp(0, 1);
        dy = 40 * (1 - k);
      } else if (local > 3.85) {
        final k = ((local - 3.85) / 0.7).clamp(0.0, 1.0);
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
