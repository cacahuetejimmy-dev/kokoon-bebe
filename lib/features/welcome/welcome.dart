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
        _scene = next % _shownScenes.length;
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
    'Avant le RDV',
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
    'Pendant le RDV',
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
    'Après le RDV',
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
    'Il grandit',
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
    'Un soir d’inquiétude',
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
const _sceneSeconds = 4.5;

/// Variante d'ouverture à comparer (simulations A, B, C).
const _variant = String.fromEnvironment('OPENING', defaultValue: 'A');

/// Moments joués : Avant / Pendant / Après le RDV (B : les cinq).
List<_Scene> get _shownScenes =>
    _variant == 'B' ? _scenes : _scenes.sublist(0, 3);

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
          (((widget.onlyScene == null ? _shownScenes.length : 1) *
                          _sceneSeconds +
                      _lead) *
                  1000)
              .round(),
    ),
  );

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
              final total = count * _sceneSeconds + _lead;
              final elapsed = reduce
                  ? _lead + _sceneSeconds / 2
                  : _c.value * total;
              final now = math.max(0.0, elapsed - _lead);
              // L'en-tête et le bas apparaissent pendant que le logo monte.
              final page = widget.drawLogo && !reduce
                  ? ((elapsed - 1.2) / 0.35).clamp(0.0, 1.0)
                  : 1.0;
              final k = (now ~/ _sceneSeconds).clamp(0, count - 1);
              final si = only ?? k;
              // À l'ouverture, les post-it sortent de derrière le logo.
              final burst = widget.drawLogo && !reduce;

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
                        SizedBox(
                          height: 40,
                          child: _moment(si, local, page, reduce),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Expanded(
                        key: _stageKey,
                        child: _stage(
                          _shownScenes[si],
                          local * _choreoSeconds / _sceneSeconds,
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
                ),
              );
              if (!widget.drawLogo || reduce) return content;
              return Stack(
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

  /// Centre du logo dessiné, dans la zone sûre de l'écran.
  Offset _logoCenter(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    return Offset(size.width / 2, size.height * 0.42 - pad.top);
  }

  final _stageKey = GlobalKey();
  final _slot = GlobalKey();
  static const _small = 92.0;

  /// Place du logo une fois posé : en haut, au centre.
  Rect _slotRect(BuildContext context) {
    final box = _slot.currentContext?.findRenderObject();
    final pad = MediaQuery.paddingOf(context);
    if (box is RenderBox && box.hasSize) {
      final o = box.localToGlobal(Offset.zero) - Offset(0, pad.top);
      return Rect.fromCenter(
        center: o + box.size.center(Offset.zero),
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

  /// Le moment en cours : Avant / Pendant / Après le RDV (3 façons).
  Widget _moment(int si, double local, double page, bool reduce) {
    final list = _shownScenes;
    // Le libellé sort de derrière le logo au début de chaque moment.
    final pop = reduce
        ? 1.0
        : Curves.easeOutBack.transform((local / 0.45).clamp(0.0, 1.0));
    final fade = reduce ? 1.0 : (local / 0.3).clamp(0.0, 1.0);
    const navy = Color(0xFF12355B);
    switch (_variant) {
      case 'A':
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
                    Container(
                      width: 14,
                      height: 2,
                      color: const Color(0xFFC9D6E4),
                    ),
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
      case 'B':
        // Étiquette qui glisse de derrière le logo à chaque moment.
        return Center(
          child: Opacity(
            opacity: fade,
            child: Transform.translate(
              offset: Offset(0, -40 * (1 - pop)),
              child: Transform.scale(
                scale: 0.6 + 0.4 * pop,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    list[si].title.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      default:
        // Grand titre qui monte sous le logo.
        return Center(
          child: Opacity(
            opacity: fade,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - pop)),
              child: Text(
                list[si].title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2540),
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
        );
    }
  }

  /// Point d'où sortent les post-it (le logo), dans la zone des post-it.
  Offset? _burstOrigin(BuildContext context) {
    final box = _stageKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final pad = MediaQuery.paddingOf(context);
    return _slotRect(context).center -
        (box.localToGlobal(Offset.zero) - Offset(0, pad.top));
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
            for (final (i, (mum, text)) in s.lines.indexed)
              _note(i, mum, text, t, noteTop[i], box.maxWidth, reduce, origin),
            _kokoon(s, t, reduce),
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
    Offset? origin,
  ) {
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
