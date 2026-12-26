import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/style.dart';
import '../../app/theme.dart';
import '../home/home_styles.dart' show smoothPath;
import '../../core/growth/growth.dart';
import '../../core/models/child.dart';

/// Courbe de croissance : repères OMS (3e, 50e, 97e percentiles) et mesures.
class GrowthChart extends StatelessWidget {
  const GrowthChart({
    super.key,
    required this.measure,
    required this.child,
    required this.points,
    required this.now,
    this.paper = false,
    this.aspectRatio = 1.1,
  });

  /// Couleurs fixes, sur papier blanc, même en ambiance sombre.
  final bool paper;
  final double aspectRatio;
  final GrowthMeasure measure;
  final Child child;
  final List<GrowthPoint> points;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Courbe ${measure.label} de ${child.firstName}',
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: CustomPaint(
          painter: _GrowthPainter(measure, child, points, now, paper),
        ),
      ),
    );
  }
}

class _GrowthPainter extends CustomPainter {
  _GrowthPainter(this.g, this.child, this.points, this.now, this.paper);
  final bool paper;

  Color get _line => paper ? const Color(0xFFDCE4EC) : KColors.line;
  Color get _muted => paper ? const Color(0xFF4B5D73) : KColors.muted;
  Color get _soft => paper ? const Color(0xFFDDEFEC) : KColors.soft;
  Color get _sage => paper ? const Color(0xFF5FA39F) : KColors.sage;
  Color get _point => paper ? const Color(0xFFB4532A) : KColors.important;
  final GrowthMeasure g;
  final Child child;
  final List<GrowthPoint> points;
  final DateTime now;

  static const _zP3 = -1.881;
  static const _zP97 = 1.881;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 36.0, bottom = 22.0, top = 8.0, right = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;
    final age = ageInMonths(child.birthDate, now);
    final maxX = math.min(60.0, math.max(6.0, (age + 3).ceilToDouble()));
    final sex = child.sex;
    var minY = whoValue(g, sex, 0, -2.5);
    var maxY = whoValue(g, sex, maxX, 2.5);
    for (final p in points) {
      minY = math.min(minY, p.value);
      maxY = math.max(maxY, p.value);
    }
    double x(double m) => left + m / maxX * w;
    double y(double v) => top + h - (v - minY) / (maxY - minY) * h;

    final grid = Paint()
      ..color = _line
      ..strokeWidth = 1;
    final text = TextPainter(textDirection: TextDirection.ltr);
    void label(String s, Offset o, {bool alignRight = false}) {
      text
        ..text = TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: paper ? 'Inter' : null,
            fontSize: 10,
            color: _muted,
          ),
        )
        ..layout();
      text.paint(canvas, alignRight ? o - Offset(text.width, 0) : o);
    }

    // Graduations.
    final stepX = maxX <= 12 ? 1 : (maxX <= 24 ? 3 : 6);
    for (var m = 0; m <= maxX; m += stepX) {
      // Le dernier repère laisse la place au mot « mois ».
      if (m < maxX) {
        label('$m', Offset(x(m * 1.0) - 4, top + h + 4));
      }
    }
    final range = maxY - minY;
    final stepY = range > 40
        ? 10.0
        : (range > 15 ? 5.0 : (range > 6 ? 2.0 : 1.0));
    for (var v = (minY / stepY).ceil() * stepY; v <= maxY; v += stepY) {
      canvas.drawLine(Offset(left, y(v)), Offset(left + w, y(v)), grid);
      label(v.toStringAsFixed(0), Offset(left - 4, y(v) - 6), alignRight: true);
    }
    label('mois', Offset(left + w - 22, top + h + 4));

    // Bande 3e–97e percentile + médiane.
    final band = Path();
    const n = 60;
    for (var i = 0; i <= n; i++) {
      final m = maxX * i / n;
      final p = Offset(x(m), y(whoValue(g, sex, m, _zP97)));
      i == 0 ? band.moveTo(p.dx, p.dy) : band.lineTo(p.dx, p.dy);
    }
    for (var i = n; i >= 0; i--) {
      final m = maxX * i / n;
      band.lineTo(x(m), y(whoValue(g, sex, m, _zP3)));
    }
    canvas.drawPath(
      band..close(),
      Paint()..color = _soft.withValues(alpha: 0.6),
    );
    Path curve(double z) {
      final p = Path();
      for (var i = 0; i <= n; i++) {
        final m = maxX * i / n;
        final o = Offset(x(m), y(whoValue(g, sex, m, z)));
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      return p;
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _sage;
    canvas
      ..drawPath(curve(_zP3), line)
      ..drawPath(curve(_zP97), line)
      ..drawPath(curve(0), line..strokeWidth = 1.8);

    // Mesures de l'enfant.
    final pts = [
      for (final p in points)
        Offset(
          x(ageInMonths(child.birthDate, p.at).clamp(0, maxX)),
          y(p.value),
        ),
    ];
    if (pts.length > 1) {
      final path = smoothPath(pts);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round
          ..color = _point,
      );
    }
    for (final p in pts) {
      canvas
        ..drawCircle(p, 4.5, Paint()..color = Colors.white)
        ..drawCircle(p, 3.5, Paint()..color = _point);
    }
    // Dernière mesure mise en avant, avec sa valeur.
    if (pts.isNotEmpty) {
      final p = pts.last;
      final tp = TextPainter(
        text: TextSpan(
          text:
              '${points.last.value.toStringAsFixed(g.decimals).replaceAll('.', ',')} ${g.unit}',
          style: kTitle(17, color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = Rect.fromLTWH(
        (p.dx - tp.width / 2 - 11).clamp(left, size.width - tp.width - 24),
        p.dy - tp.height - 28,
        tp.width + 22,
        tp.height + 12,
      );
      canvas
        ..drawCircle(p, 8, Paint()..color = Colors.white)
        ..drawCircle(p, 6, Paint()..color = _point)
        ..drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(14)),
          Paint()..color = _point,
        );
      tp.paint(canvas, box.topLeft + const Offset(11, 6));
    }
  }

  @override
  bool shouldRepaint(_GrowthPainter old) =>
      old.points != points || old.g != g || old.child != child;
}
