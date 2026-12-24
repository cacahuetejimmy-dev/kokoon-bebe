import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';

/// Koko, la mascotte de l'assistant : un petit cocon vert avec une pousse,
/// des joues roses et des yeux qui clignent de temps en temps.
class KokoAvatar extends StatefulWidget {
  const KokoAvatar({
    super.key,
    this.size = 52,
    this.happy = false,
    this.animate = true,
  });
  final double size;

  /// Yeux en croissant (célébration).
  final bool happy;

  /// Les tests désactivent l'animation pour pouvoir attendre le calme.
  final bool animate;

  @override
  State<KokoAvatar> createState() => _KokoAvatarState();
}

class _KokoAvatarState extends State<KokoAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate && !_disabled) _c.repeat();
  }

  static bool _disabled = false;

  /// Coupe les animations (tests de widgets).
  static void disableAnimations() => _disabled = true;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Réglages > Apparence > Animations (ou réglage du téléphone).
    final still = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (still && _c.isAnimating) {
      _c.stop();
    } else if (!still && widget.animate && !_disabled && !_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Koko',
      image: true,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          // Clignement rapide vers 92 % du cycle, petit rebond doux.
          final blink = t > 0.92 && t < 0.97
              ? 1 - math.sin((t - 0.92) / 0.05 * math.pi)
              : 1.0;
          final bob = math.sin(t * 2 * math.pi) * widget.size * 0.02;
          return Transform.translate(
            offset: Offset(0, bob),
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _KokoPainter(
                accent: scheme.primary,
                accent2: Color.lerp(
                  scheme.primary,
                  const Color(0xFFC0703A),
                  0.55,
                )!,
                soft: Color.lerp(scheme.primary, Colors.white, 0.78)!,
                eyeOpen: blink.clamp(0.08, 1.0),
                happy: widget.happy,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// À appeler une fois dans les tests (animations infinies sinon).
void disableKokoAnimations() => _KokoAvatarState.disableAnimations();

/// Vrai quand les animations de Koko sont coupées (tests).
bool get kokoAnimationsDisabled => _KokoAvatarState._disabled;

class _KokoPainter extends CustomPainter {
  _KokoPainter({
    required this.accent,
    required this.accent2,
    required this.soft,
    required this.eyeOpen,
    required this.happy,
  });
  final Color accent;
  final Color accent2;
  final Color soft;
  final double eyeOpen;
  final bool happy;

  @override
  void paint(Canvas canvas, Size size) {
    // Dessin d'origine sur 48 × 48.
    final k = size.width / 48;
    canvas.scale(k);
    const ink = Color(0xFF2F3A2A);

    // Pousse sur la tête.
    final leaf = Path()
      ..moveTo(24, 4)
      ..cubicTo(27, 4, 29, 6, 29, 8)
      ..cubicTo(27, 8, 25, 7, 24, 4)
      ..close();
    canvas.drawPath(leaf, Paint()..color = accent2);

    // Corps.
    final body = Rect.fromCenter(
      center: const Offset(24, 27),
      width: 34,
      height: 36,
    );
    canvas.drawOval(body, Paint()..color = soft);
    canvas.drawOval(
      body,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Visage clair dans le cocon coloré : plus vivant qu'une teinte unique.
    if (KStyle.current.isNew) {
      canvas.drawOval(
        body.deflate(1.2),
        Paint()..color = Color.lerp(accent, Colors.white, 0.45)!,
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(24, 30), width: 28, height: 25),
        Paint()..color = const Color(0xFFFFEBDA),
      );
    }

    // Bord du cocon.
    final band = Path()
      ..moveTo(11, 22)
      ..cubicTo(15, 19, 33, 19, 37, 22);
    if (!KStyle.current.isNew)
      canvas.drawPath(
        band,
        Paint()
          ..color = accent2
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );

    // Yeux.
    final eye = Paint()..color = ink;
    if (happy) {
      final stroke = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round;
      for (final x in [18.0, 30.0]) {
        canvas.drawArc(
          Rect.fromCenter(center: Offset(x, 29), width: 5, height: 4),
          math.pi,
          math.pi,
          false,
          stroke,
        );
      }
    } else {
      for (final x in [18.0, 30.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, 28),
            width: 4.4,
            height: 5.2 * eyeOpen,
          ),
          eye,
        );
      }
    }

    // Sourire.
    final smile = Path()
      ..moveTo(19.5, 34)
      ..cubicTo(22, 36.2, 26, 36.2, 28.5, 34);
    canvas.drawPath(
      smile,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Joues.
    final cheek = Paint()..color = const Color(0xCCF2B8A0);
    canvas.drawCircle(const Offset(14, 33), 2.2, cheek);
    canvas.drawCircle(const Offset(34, 33), 2.2, cheek);
  }

  @override
  bool shouldRepaint(_KokoPainter old) =>
      old.eyeOpen != eyeOpen || old.accent != accent || old.happy != happy;
}
