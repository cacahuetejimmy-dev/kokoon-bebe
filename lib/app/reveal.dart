import 'package:material_ui/material_ui.dart';

import 'session.dart';

/// Les cartes apparaissent en glissant vers le haut quand elles entrent à
/// l'écran (au lancement, puis au fil du défilement).
List<Widget> revealAll(List<Widget> children) => [
  for (final (i, c) in children.indexed)
    c is SizedBox ? c : Reveal(delay: i < 8 ? i * 45 : 0, child: c),
];

class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = 0});
  final Widget child;

  /// En millisecondes.
  final int delay;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    var on = true;
    try {
      on =
          SessionScope.of(context).prefs.animations &&
          !MediaQuery.of(context).disableAnimations;
    } catch (_) {}
    if (!on) {
      _c.value = 1;
    } else {
      Future<void>.delayed(Duration(milliseconds: widget.delay), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      final t = Curves.easeOutCubic.transform(_c.value);
      return Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 28 * (1 - t)),
          child: Transform.scale(scale: 0.97 + 0.03 * t, child: child),
        ),
      );
    },
    child: widget.child,
  );
}
