import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/journal.dart';
import '../../core/models/transmission.dart';
import '../coach/coach.dart';
import 'day_marks.dart';

/// Couleurs des repères : assez franches pour se lire sur fond clair ou
/// sombre, et distinctes pour les daltoniens (l'icône les nomme aussi).
Color markColor(MarkRow r) => switch (r) {
  MarkRow.repas => const Color(0xFFD9702B),
  MarkRow.dodo =>
    KColors.dark ? const Color(0xFF7B80E0) : const Color(0xFF6469CC),
  MarkRow.change => const Color(0xFF1F9A78),
};

/// La journée en un coup d'œil. On glisse, ou on touche les flèches, pour
/// revoir les jours d'avant ; toucher un repère dit ce que c'est.
class DayView extends StatefulWidget {
  const DayView({
    super.key,
    required this.childId,
    required this.entries,
    required this.transmissions,
    required this.back,
    required this.onBack,
  });
  final String childId;
  final List<JournalEntry> entries;
  final List<Transmission> transmissions;

  /// Jours en arrière (0 = aujourd'hui).
  final int back;
  final ValueChanged<int> onBack;

  @override
  State<DayView> createState() => _DayViewState();
}

class _DayViewState extends State<DayView> {
  DayMark? _picked;
  double _dragged = 0;

  void _go(int back) {
    if (back < 0 || back > 60) return;
    setState(() => _picked = null);
    widget.onBack(back);
  }

  @override
  Widget build(BuildContext context) {
    final now = SessionScope.of(context).clock();
    final back = widget.back;
    final day = DateTime(now.year, now.month, now.day - back);
    final marks = dayMarks(
      entries: widget.entries,
      transmissions: widget.transmissions,
      childId: widget.childId,
      day: day,
      now: now,
    );
    final sleep = sleepBetween(
      widget.entries,
      widget.childId,
      day,
      dayAfter(day),
      now,
    );
    // Le repère touché, retrouvé après une mise à jour du journal.
    final picked = _picked == null
        ? null
        : marks
              .where((m) => m.row == _picked!.row && m.start == _picked!.start)
              .firstOrNull;
    final text = picked == null
        ? dayRemark(marks, sleep, today: back == 0)
        : '${picked.note ? picked.row.label : picked.label} · ${picked.when}'
              '${picked.by == null ? '' : '\n${picked.by} : ${picked.label}'}';
    void pick(DayMark? m) => setState(() => _picked = m);
    final chart = _Band(
      day: day,
      now: now,
      marks: marks,
      picked: picked,
      onPick: pick,
    );
    return CoachTarget(
      id: 'j-frise',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _dragged = 0,
        onHorizontalDragUpdate: (d) => _dragged += d.primaryDelta ?? 0,
        // Un geste lent compte autant qu'un geste vif.
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          final way = _dragged.abs() > 40 ? _dragged : (v.abs() > 200 ? v : 0);
          if (way != 0) _go(back + (way > 0 ? 1 : -1));
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DaySwitch(day: day, now: now, back: back, onBack: _go),
              Semantics(
                label: dayRemark(marks, sleep, today: back == 0),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  child: KeyedSubtree(key: ValueKey(back), child: chart),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                text,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.35,
                  fontWeight: picked == null
                      ? FontWeight.w600
                      : FontWeight.w800,
                  color: picked == null ? KColors.muted : KColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « ‹ Aujourd'hui › »
class DaySwitch extends StatelessWidget {
  const DaySwitch({
    super.key,
    required this.day,
    required this.now,
    required this.back,
    required this.onBack,
  });
  final DateTime day, now;
  final int back;
  final ValueChanged<int> onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'Jour précédent',
        icon: const Icon(Icons.chevron_left),
        onPressed: () => onBack(back + 1),
      ),
      Expanded(
        child: Text(
          back == 0
              ? 'Aujourd’hui'
              : back == 1
              ? 'Hier'
              : capitalize(frDay(day)),
          textAlign: TextAlign.center,
          style: kTitle(16),
        ),
      ),
      IconButton(
        tooltip: 'Jour suivant',
        icon: const Icon(Icons.chevron_right),
        onPressed: back == 0 ? null : () => onBack(back - 1),
      ),
    ],
  );
}

double _hours(DateTime d, DateTime day) =>
    (d.difference(day).inSeconds / 3600).clamp(0, 24).toDouble();

/// Bande de 24 h : une ligne par sorte, de minuit à minuit.
class _Band extends StatelessWidget {
  const _Band({
    required this.day,
    required this.now,
    required this.marks,
    required this.picked,
    required this.onPick,
  });
  final DateTime day, now;
  final List<DayMark> marks;
  final DayMark? picked;
  final ValueChanged<DayMark?> onPick;

  static const _row = 30.0;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Column(
        children: [
          for (final r in MarkRow.values)
            SizedBox(
              height: _row,
              child: Center(
                child: Semantics(
                  label: r.label,
                  child: KBadge(r.glyph, size: 25),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(width: 10),
      Expanded(
        child: LayoutBuilder(
          builder: (context, box) => GestureDetector(
            onTapUp: (d) {
              final row = (d.localPosition.dy ~/ _row).clamp(0, 2);
              final h = d.localPosition.dx / box.maxWidth * 24;
              DayMark? best;
              var gap = 1.5; // une heure et demie autour du doigt
              for (final m in marks) {
                if (m.row.index != row) continue;
                final a = _hours(m.start, day);
                final b = m.end == null ? a : _hours(m.end!, day);
                final g = h < a ? a - h : (h > b ? h - b : 0.0);
                if (g < gap) (best, gap) = (m, g);
              }
              onPick(best);
            },
            child: CustomPaint(
              size: Size(box.maxWidth, _row * 3 + 18),
              painter: _BandPainter(
                day: day,
                now: now,
                marks: marks,
                picked: picked,
                row: _row,
                font: DefaultTextStyle.of(context).style.fontFamily,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _BandPainter extends CustomPainter {
  _BandPainter({
    required this.day,
    required this.now,
    required this.marks,
    required this.picked,
    required this.row,
    this.font,
  });
  final DateTime day, now;
  final List<DayMark> marks;
  final DayMark? picked;
  final double row;
  final String? font;

  @override
  void paint(Canvas canvas, Size size) {
    double x(double h) => h / 24 * size.width;
    final today = dayStart(now) == day;
    for (final r in MarkRow.values) {
      final y = r.index * row + row / 2;
      canvas.drawRRect(
        RRect.fromLTRBR(0, y - 9, size.width, y + 9, const Radius.circular(9)),
        Paint()..color = KColors.tint(_tint(r)).withValues(alpha: 0.45),
      );
    }
    for (final h in const [0, 6, 12, 18, 24]) {
      if (h != 0 && h != 24) {
        canvas.drawLine(
          Offset(x(h.toDouble()), 2),
          Offset(x(h.toDouble()), row * 3),
          Paint()
            ..color = KColors.line
            ..strokeWidth = 1,
        );
      }
      final t = _text('$h h', KColors.muted, 11.5, font);
      t.paint(
        canvas,
        Offset(
          (x(h.toDouble()) - t.width / 2).clamp(0, size.width - t.width),
          row * 3 + 3,
        ),
      );
    }
    for (final m in marks) {
      final y = m.row.index * row + row / 2;
      final a = x(_hours(m.start, day));
      final color = markColor(m.row);
      final on = identical(m, picked);
      if (m.end != null) {
        final b = math.max(x(_hours(m.end!, day)), a + 6);
        final r = RRect.fromLTRBR(a, y - 9, b, y + 9, const Radius.circular(7));
        canvas.drawRRect(r, Paint()..color = color);
        if (on) _ring(canvas, r.inflate(3));
      } else {
        final c = Offset(a.clamp(7, size.width - 7), y);
        drawMark(canvas, c, 6.5, color, hollow: m.note);
        if (on) {
          _ring(
            canvas,
            RRect.fromRectXY(Rect.fromCircle(center: c, radius: 11), 11, 11),
          );
        }
      }
    }
    if (today) {
      final n = x(_hours(now, day));
      canvas
        ..drawLine(
          Offset(n, 0),
          Offset(n, row * 3),
          Paint()
            ..color = KColors.ink
            ..strokeWidth = 2,
        )
        ..drawCircle(Offset(n, 1), 4, Paint()..color = KColors.ink);
    }
  }

  static int _tint(MarkRow r) => switch (r) {
    MarkRow.repas => 0,
    MarkRow.dodo => 1,
    MarkRow.change => 2,
  };

  void _ring(Canvas canvas, RRect r) => canvas.drawRRect(
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = KColors.ink,
  );

  @override
  bool shouldRepaint(_BandPainter old) => true;
}

/// Point plein pour le journal, creux pour un mot reçu de la nounou.
void drawMark(
  Canvas canvas,
  Offset c,
  double r,
  Color color, {
  bool hollow = false,
}) {
  canvas.drawCircle(c, r + 2, Paint()..color = KColors.card);
  if (hollow) {
    canvas.drawCircle(
      c,
      r - 1.25,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color,
    );
  } else {
    canvas.drawCircle(c, r, Paint()..color = color);
  }
}

TextPainter _text(String s, Color c, double size, String? font) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: font,
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: c,
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout();
