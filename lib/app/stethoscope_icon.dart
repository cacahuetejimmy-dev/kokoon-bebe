import 'package:material_ui/material_ui.dart';

/// Stéthoscope dessiné (pas d'icône Material équivalente) : l'outil du
/// médecin pour écouter le cœur, symbole du bouton Consulter.
class StethoscopeIcon extends StatelessWidget {
  const StethoscopeIcon({super.key, this.size = 24, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _StethoscopePainter(
        color ?? IconTheme.of(context).color ?? Colors.white,
      ),
    ),
  );
}

class _StethoscopePainter extends CustomPainter {
  _StethoscopePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    // Embouts d'oreilles.
    canvas.drawCircle(Offset(5 * s, 2.6 * s), 1.3 * s, fill);
    canvas.drawCircle(Offset(13 * s, 2.6 * s), 1.3 * s, fill);
    // Les deux branches qui se rejoignent en U.
    final tubes = Path()
      ..moveTo(5 * s, 3.5 * s)
      ..lineTo(5 * s, 9 * s)
      ..cubicTo(5 * s, 13.2 * s, 13 * s, 13.2 * s, 13 * s, 9 * s)
      ..lineTo(13 * s, 3.5 * s);
    canvas.drawPath(tubes, line);
    // Tube unique qui descend puis remonte vers le pavillon.
    final tube = Path()
      ..moveTo(9 * s, 12.2 * s)
      ..lineTo(9 * s, 16 * s)
      ..cubicTo(9 * s, 21.5 * s, 18.5 * s, 21.5 * s, 18.5 * s, 16 * s)
      ..lineTo(18.5 * s, 13.6 * s);
    canvas.drawPath(tube, line);
    // Pavillon (la partie posée sur la poitrine).
    canvas.drawCircle(Offset(18.5 * s, 11 * s), 2.6 * s, line);
    canvas.drawCircle(Offset(18.5 * s, 11 * s), 1 * s, fill);
  }

  @override
  bool shouldRepaint(_StethoscopePainter old) => old.color != color;
}
