import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Une petite pluie de confettis (1,6 s) pour les célébrations.
class Confetti extends StatefulWidget {
  const Confetti({super.key, this.count = 28});
  final int count;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..forward();
  final _rand = math.Random(7);
  late final _bits = [
    for (var i = 0; i < widget.count; i++)
      (
        x: _rand.nextDouble(),
        drift: (_rand.nextDouble() - 0.5) * 0.3,
        delay: _rand.nextDouble() * 0.3,
        spin: _rand.nextDouble() * 6,
        color: const [
          Color(0xFF87A96B),
          Color(0xFFC0703A),
          Color(0xFFF2B8A0),
          Color(0xFF4E8FB8),
          Color(0xFFE8C547),
        ][i % 5],
      ),
  ];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => CustomPaint(painter: _Painter(_c.value, _bits)),
  );
}

class _Painter extends CustomPainter {
  _Painter(this.t, this.bits);
  final double t;
  final List<({double x, double drift, double delay, double spin, Color color})>
  bits;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    for (final b in bits) {
      final p = ((t - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final x = (b.x + b.drift * p) * size.width;
      final y = -10 + p * (size.height + 30);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin * p * math.pi);
      canvas.drawRect(
        const Rect.fromLTWH(-3, -5, 6, 10),
        Paint()..color = b.color.withValues(alpha: 1 - p * 0.6),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.t != t;
}
