import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../koko/koko_avatar.dart';
import 'weather.dart';

/// Le temps qu'il fait, en mouvement : soleil qui rayonne, nuages qui
/// passent, pluie, neige, nappes de brume. Immobile si les animations sont
/// coupées (Réglages > Apparence, ou réglage du téléphone).
class WeatherSky extends StatefulWidget {
  const WeatherSky({
    super.key,
    required this.sky,
    this.day = true,
    this.front = false,
    this.sun = const Offset(0.66, 0.60),
  });
  final Sky sky;
  final bool day;

  /// Seulement ce qui tombe, pour passer devant un dessin.
  final bool front;

  /// Place du soleil ou de la lune, en part de la largeur et de la hauteur.
  final Offset sun;

  @override
  State<WeatherSky> createState() => _WeatherSkyState();
}

class _WeatherSkyState extends State<WeatherSky>
    with SingleTickerProviderStateMixin {
  /// Secondes écoulées. L'image arrêtée montre déjà le temps qu'il fait.
  final _time = ValueNotifier<double>(3);
  late final Ticker _ticker = createTicker(
    (d) => _time.value = 3 + d.inMicroseconds / 1e6,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still =
        kokoAnimationsDisabled ||
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    if (still && _ticker.isActive) {
      _ticker.stop();
    } else if (!still && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: ClipRect(
        child: CustomPaint(
          size: Size.infinite,
          painter: _WeatherPainter(
            _time,
            widget.sky,
            day: widget.day,
            front: widget.front,
            sun: widget.sun,
            dark: KColors.dark,
          ),
        ),
      ),
    ),
  );
}

class _WeatherPainter extends CustomPainter {
  _WeatherPainter(
    this.time,
    this.sky, {
    required this.day,
    required this.front,
    required this.sun,
    required this.dark,
  }) : super(repaint: time);
  final ValueNotifier<double> time;
  final Sky sky;
  final bool day, front, dark;
  final Offset sun;

  /// Suite de nombres fixes entre 0 et 1 : la même goutte garde sa place.
  static double _r(int i, int salt) {
    final x = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
    return x - x.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    if (!front) {
      switch (sky) {
        case Sky.soleil:
          _star(canvas, size, t, 1);
          _clouds(canvas, size, t, 1, alpha: 0.6);
        case Sky.eclaircies:
          _star(canvas, size, t, 1);
          _clouds(canvas, size, t, 3, alpha: 0.9);
        case Sky.nuages:
          _clouds(canvas, size, t, 5, alpha: 0.9);
        case Sky.brume:
          _star(canvas, size, t, 0.45);
          _mist(canvas, size, t, bands: 5, alpha: 0.5, from: 0.45);
        case Sky.brouillard:
          _mist(canvas, size, t, bands: 9, alpha: 0.62, from: 0.02);
        case Sky.pluie:
          _clouds(canvas, size, t, 4, alpha: 0.85, grey: 0.35);
        case Sky.neige:
          _clouds(canvas, size, t, 3, alpha: 0.8);
        case Sky.orage:
          _clouds(canvas, size, t, 5, alpha: 0.9, grey: 0.6);
          _lightning(canvas, size, t);
      }
    }
    switch (sky) {
      case Sky.pluie:
        _rain(canvas, size, t, front ? 0.5 : 1);
      case Sky.orage:
        _rain(canvas, size, t, front ? 0.6 : 1.3);
      case Sky.neige:
        _snow(canvas, size, t, front ? 0.4 : 1);
      default:
    }
  }

  void _star(Canvas canvas, Size size, double t, double force) {
    // Dans un ciel agrandi, il reste à côté du prénom.
    final c = Offset(size.width * sun.dx, math.min(size.height * sun.dy, 157));
    final r = math.min(28.0, size.height * 0.15);
    final glow = day ? const Color(0xFFFFD27A) : const Color(0xFFFFFBEF);
    final halo = r * (2.7 + 0.25 * math.sin(t * 1.3));
    canvas.drawCircle(
      c,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: 0.6 * force),
            glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: halo)),
    );
    if (day && force == 1) {
      final ray = Paint()
        ..color = glow
        ..strokeWidth = r * 0.16
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final a = t * 0.18 + i * math.pi / 6;
        final d = Offset(math.cos(a), math.sin(a));
        final long = r * (1.62 + 0.14 * math.sin(t * 2.2 + i * 2.1));
        canvas.drawLine(c + d * r * 1.3, c + d * long, ray);
      }
    }
    canvas.drawCircle(c, r, Paint()..color = glow.withValues(alpha: force));
    if (!day) {
      final p = Paint()..color = const Color(0x22B9A86A);
      canvas
        ..drawCircle(c + Offset(-r * 0.3, -r * 0.2), r * 0.2, p)
        ..drawCircle(c + Offset(r * 0.32, r * 0.25), r * 0.27, p);
    }
  }

  void _clouds(
    Canvas canvas,
    Size size,
    double t,
    int n, {
    required double alpha,
    double grey = 0,
  }) {
    final unit = math.min(1.0, size.height / 230);
    for (var i = 0; i < n; i++) {
      final s = (0.75 + 0.55 * _r(i, 1)) * unit;
      final wide = 150 * s;
      final span = size.width + wide;
      // Réparties à intervalles réguliers, elles ne se rattrapent jamais.
      final x = ((i / n + 0.55) * span + t * 7) % span - wide;
      final y = size.height * (0.16 + 0.42 * ((i * 0.41) % 1));
      final color = Color.lerp(
        dark ? const Color(0xFF6B7C90) : Colors.white,
        dark ? const Color(0xFF3B4756) : const Color(0xFF8A9BAC),
        grey,
      )!.withValues(alpha: alpha * (dark ? 0.6 : 1));
      final p = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y + 26 * s, 128 * s, 30 * s),
            Radius.circular(15 * s),
          ),
        );
      for (final (cx, cy, r) in const [
        (40, 28, 22),
        (72, 20, 27),
        (98, 32, 17),
      ]) {
        p.addOval(
          Rect.fromCircle(
            center: Offset(x + cx * s, y + cy * s),
            radius: r * s,
          ),
        );
      }
      canvas.drawPath(p, Paint()..color = color);
    }
  }

  void _rain(Canvas canvas, Size size, double t, double amount) {
    final n = (size.width * size.height / 1300 * amount).round().clamp(14, 120);
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    final color = dark ? const Color(0xFFA9CBE6) : const Color(0xFF3F7596);
    for (var i = 0; i < n; i++) {
      final near = 0.6 + 0.4 * _r(i, 3);
      final long = 13.0 * near;
      final h = size.height + long;
      final y = (_r(i, 4) * h + t * 300 * near) % h;
      final x = _r(i, 5) * (size.width + 30) - y * 0.12;
      p.color = color.withValues(alpha: 0.5 * near);
      canvas.drawLine(Offset(x, y - long), Offset(x - long * 0.12, y), p);
    }
  }

  void _snow(Canvas canvas, Size size, double t, double amount) {
    final n = (size.width * size.height / 1500 * amount).round().clamp(12, 90);
    final p = Paint();
    // Un liseré bleuté : les flocons se voient aussi sur un ciel clair.
    final edge = Paint()..color = const Color(0x407FA3C2);
    for (var i = 0; i < n; i++) {
      final near = 0.5 + 0.5 * _r(i, 6);
      final r = 3.4 * near;
      final h = size.height + 10;
      final y = (_r(i, 7) * h + t * 34 * near) % h - 5;
      final x =
          _r(i, 8) * size.width + 9 * math.sin(t * (0.6 + near) + i * 1.7);
      p.color = Colors.white.withValues(alpha: 0.75 + 0.25 * near);
      if (!dark) canvas.drawCircle(Offset(x, y), r + 0.9, edge);
      canvas.drawCircle(Offset(x, y), r, p);
    }
  }

  void _mist(
    Canvas canvas,
    Size size,
    double t, {
    required int bands,
    required double alpha,
    required double from,
  }) {
    final base = dark ? const Color(0xFF8797A6) : Colors.white;
    for (var i = 0; i < bands; i++) {
      final w = size.width * (0.8 + 0.5 * _r(i, 9));
      final h = size.height * (0.13 + 0.08 * _r(i, 10));
      final y = size.height * (from + (1 - from) * (i + 0.5) / bands);
      final x =
          size.width * (0.5 + 0.32 * math.sin(t * 0.22 + i * 2.4)) - w / 2;
      final a =
          alpha *
          (dark ? 0.35 : 1) *
          (0.75 + 0.25 * math.sin(t * 0.5 + i * 1.3));
      final rect = Rect.fromLTWH(x, y - h / 2, w, h);
      // Un ovale en dégradé : doux sans flou coûteux.
      canvas
        ..save()
        ..translate(rect.center.dx, rect.center.dy)
        ..scale(w / 2, h);
      canvas
        ..drawCircle(
          Offset.zero,
          1,
          Paint()
            ..shader = RadialGradient(
              colors: [
                base.withValues(alpha: a),
                base.withValues(alpha: a * 0.7),
                base.withValues(alpha: 0),
              ],
              stops: const [0, 0.5, 1],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1)),
        )
        ..restore();
    }
  }

  /// Un éclair toutes les 6 s, avec une lueur douce, sans clignotement.
  void _lightning(Canvas canvas, Size size, double t) {
    final k = t % 6;
    if (k > 0.9) return;
    final a = 1 - k / 0.9;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFF7D6).withValues(alpha: 0.28 * a),
    );
    final x = size.width * (0.55 + 0.3 * _r(t ~/ 6, 11));
    final s = size.height * 0.5;
    final y = size.height * 0.3;
    canvas.drawPath(
      Path()
        ..moveTo(x, y)
        ..lineTo(x - s * 0.13, y + s * 0.36)
        ..lineTo(x + s * 0.02, y + s * 0.36)
        ..lineTo(x - s * 0.09, y + s * 0.8)
        ..lineTo(x + s * 0.18, y + s * 0.25)
        ..lineTo(x + s * 0.04, y + s * 0.25)
        ..lineTo(x + s * 0.13, y)
        ..close(),
      Paint()..color = const Color(0xFFFFD75E).withValues(alpha: a),
    );
  }

  @override
  bool shouldRepaint(_WeatherPainter old) =>
      old.sky != sky ||
      old.day != day ||
      old.dark != dark ||
      old.front != front ||
      old.sun != sun;
}
