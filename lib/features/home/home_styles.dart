import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/person_pill.dart';
import '../../app/session.dart';
import '../../app/stethoscope_icon.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/growth/growth.dart';
import '../../core/models/child.dart';
import '../../core/models/measurement.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../settings/settings_screen.dart';

void _settings(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));

class _SyncMark extends StatelessWidget {
  const _SyncMark(this.pending);
  final bool pending;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        pending ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
        size: 17,
        color: KColors.sageDark,
      ),
      const SizedBox(width: 5),
      Text(
        pending ? 'En attente' : 'Synchronisé',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: KColors.sageDark,
        ),
      ),
    ],
  );
}

/// En-tête de l'accueil dans le style choisi.
class StyledHeader extends StatelessWidget {
  const StyledHeader({
    super.key,
    required this.kids,
    required this.current,
    required this.pending,
    required this.onSelect,
  });
  final List<Child> kids;
  final Child current;
  final bool pending;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => switch (KStyle.current) {
    KStyle.carnet => _carnet(context),
    KStyle.mosaique => _mosaique(context),
    _ => _cocon(context),
  };

  String _hello(DateTime now) =>
      now.hour < 5 || now.hour >= 18 ? 'Bonsoir' : 'Bonjour';

  // ---------------------------------------------------------------- Cocon
  Widget _cocon(BuildContext context) {
    final s = SessionScope.of(context);
    final now = s.clock();
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 262 + top,
      child: CustomPaint(
        painter: _SkyPainter(now.hour + now.minute / 60, KColors.accent),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, top + 14, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      capitalize(frDay(now)),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: KColors.ink,
                      ),
                    ),
                  ),
                  const PersonPill(),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Réglages',
                    style: IconButton.styleFrom(
                      backgroundColor: KColors.card,
                      foregroundColor: KColors.ink,
                    ),
                    icon: const Icon(Icons.tune),
                    onPressed: () => _settings(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${_hello(now)} ${s.me.label}',
                style: KStyle.current.title(31),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  for (final k in kids) ...[
                    _medal(k, k.id == current.id),
                    if (k.id == current.id) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(k.firstName, style: KStyle.current.title(22)),
                            const SizedBox(height: 3),
                            Text(
                              k.ageLabel(now),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: KColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            _SyncMark(pending),
                          ],
                        ),
                      ),
                    ] else
                      const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _medal(Child k, bool on) => Semantics(
    button: true,
    selected: on,
    label: k.firstName,
    child: GestureDetector(
      onTap: () => onSelect(k.id),
      child: Container(
        width: on ? 76 : 52,
        height: on ? 76 : 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? KColors.accent : KColors.card,
          border: Border.all(color: KColors.card, width: on ? 4 : 0),
          boxShadow: [
            BoxShadow(
              color: KColors.accent.withValues(alpha: 0.25),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Text(
          k.firstName.characters.first.toUpperCase(),
          style: KStyle.current.title(
            on ? 32 : 20,
            color: on ? Colors.white : KColors.sageDark,
          ),
        ),
      ),
    ),
  );

  // --------------------------------------------------------------- Carnet
  Widget _carnet(BuildContext context) {
    final s = SessionScope.of(context);
    final now = s.clock();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_hello(now)} ${s.me.label}\n${capitalize(frDay(now))}',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: KColors.muted,
                ),
              ),
            ),
            const PersonPill(),
            IconButton(
              tooltip: 'Réglages',
              icon: const Icon(Icons.tune),
              onPressed: () => _settings(context),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            for (final k in kids)
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Semantics(
                  button: true,
                  selected: k.id == current.id,
                  child: GestureDetector(
                    onTap: () => onSelect(k.id),
                    child: Text(
                      k.firstName,
                      style: KStyle.current.title(
                        k.id == current.id ? 60 : 27,
                        color: k.id == current.id
                            ? KColors.sageDark
                            : KColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                current.ageLabel(now),
                style: KStyle.current.title(23),
              ),
            ),
            _SyncMark(pending),
          ],
        ),
        const SizedBox(height: 6),
        _WeightLine(child: current),
      ],
    );
  }

  // ------------------------------------------------------------- Mosaïque
  Widget _mosaique(BuildContext context) {
    final s = SessionScope.of(context);
    final now = s.clock();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                capitalize(frDay(now)),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: KColors.muted,
                ),
              ),
            ),
            _SyncMark(pending),
            IconButton(
              tooltip: 'Réglages',
              icon: const Icon(Icons.tune),
              onPressed: () => _settings(context),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                '${_hello(now)} ${s.me.label}',
                style: KStyle.current.title(33),
              ),
            ),
            const PersonPill(),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (i, k) in kids.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                flex: k.id == current.id ? 5 : 3,
                child: Material(
                  color: k.id == current.id ? KColors.ink : KColors.card,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => onSelect(k.id),
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k.firstName,
                            style: KStyle.current.title(
                              20,
                              color: k.id == current.id
                                  ? KColors.cream
                                  : KColors.ink,
                            ),
                          ),
                          if (k.id == current.id)
                            Text(
                              k.ageLabel(now),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: KColors.cream,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// Le ciel suit l'heure : aube, plein jour, soir. Collines à la couleur
/// principale.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.hour, this.accent);
  final double hour;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final evening = hour >= 18 || hour < 6;
    final dawn = hour >= 6 && hour < 10;
    // Teinte vive tirée de la couleur principale, pour un ciel lumineux.
    final hsl = HSLColor.fromColor(accent);
    var high = hsl
        .withSaturation(math.min(1, hsl.saturation * 0.85))
        .withLightness(evening ? 0.74 : 0.79)
        .toColor();
    var low = evening
        ? const Color(0xFFFFD3C4)
        : (dawn ? const Color(0xFFFFE6C9) : const Color(0xFFFFF3DD));
    if (KColors.dark) {
      high = Color.lerp(accent, Colors.black, 0.55)!;
      low = Color.lerp(accent, KColors.cream, 0.6)!;
    }
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            high,
            Color.lerp(high, KColors.dark ? low : Colors.white, 0.6)!,
            low,
          ],
          stops: const [0, 0.5, 0.9],
        ).createShader(r),
    );
    // Soleil ou lune, plus haut en milieu de journée.
    final day = evening ? 0.7 : math.sin((hour - 6) / 12 * math.pi);
    final c = Offset(size.width * 0.66, size.height * (0.80 - 0.10 * day));
    final glow = evening ? const Color(0xFFFFFBEF) : const Color(0xFFFFD27A);
    canvas
      ..drawCircle(
        c,
        74,
        Paint()
          ..shader = RadialGradient(
            colors: [glow.withValues(alpha: 0.55), glow.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: 74)),
      )
      ..drawCircle(c, 28, Paint()..color = glow);
    Path hill(double y0, double y1, double y2) => Path()
      ..moveTo(0, size.height * y0)
      ..cubicTo(
        size.width * 0.3,
        size.height * y1,
        size.width * 0.62,
        size.height * y2,
        size.width,
        size.height * y0,
      )
      ..lineTo(size.width, size.height + 1)
      ..lineTo(0, size.height + 1)
      ..close();
    canvas
      ..drawPath(
        hill(0.80, 0.66, 0.98),
        Paint()..color = Color.lerp(high, accent, 0.30)!,
      )
      ..drawPath(
        hill(0.90, 1.02, 0.76),
        Paint()..color = Color.lerp(high, accent, 0.08)!,
      )
      ..drawPath(hill(0.97, 0.90, 1.0), Paint()..color = KColors.cream);
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.hour != hour || old.accent != accent;
}

/// La vraie courbe de poids de l'enfant, en filet sous son prénom.
class _WeightLine extends StatelessWidget {
  const _WeightLine({required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return StreamBuilder<List<ConsultationReport>>(
      stream: s.consultations.watchItems(),
      builder: (context, reports) => StreamBuilder<List<Measurement>>(
        stream: s.measures.watchItems(),
        builder: (context, measures) => StreamBuilder<List<Appointment>>(
          stream: s.appointments.watchItems(),
          builder: (context, appts) {
            final pts = growthPoints(
              GrowthMeasure.weight,
              childId: child.id,
              reports: reports.data ?? const [],
              measures: measures.data ?? const [],
              appointmentDates: {
                for (final a in appts.data ?? const <Appointment>[])
                  a.id: a.scheduledAt,
              },
            );
            if (pts.length < 2) {
              return Divider(color: KColors.sageDark, thickness: 1.5);
            }
            return SizedBox(
              height: 74,
              width: double.infinity,
              child: CustomPaint(
                painter: _LinePainter(
                  pts,
                  KColors.sageDark,
                  KColors.important,
                  KStyle.current.title(19, color: KColors.important),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.pts, this.color, this.dot, this.style);
  final List<GrowthPoint> pts;
  final Color color, dot;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final t0 = pts.first.at, t1 = pts.last.at;
    final span = math.max(1, t1.difference(t0).inMinutes);
    final lo = pts.map((p) => p.value).reduce(math.min);
    final hi = pts.map((p) => p.value).reduce(math.max);
    final w = size.width - 74;
    final o = [
      for (final p in pts)
        Offset(
          p.at.difference(t0).inMinutes / span * w,
          size.height -
              8 -
              (hi == lo ? 0.5 : (p.value - lo) / (hi - lo)) *
                  (size.height - 26),
        ),
    ];
    final path = smoothPath(o);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    for (final p in o) {
      canvas.drawCircle(p, 2.6, Paint()..color = color);
    }
    canvas.drawCircle(o.last, 5, Paint()..color = dot);
    final tp = TextPainter(
      text: TextSpan(
        text: '${pts.last.value.toStringAsFixed(1).replaceAll('.', ',')} kg',
        style: style,
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o.last + Offset(12, -tp.height / 2));
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.pts != pts || old.color != color;
}

/// Courbe lissée sans dépasser les points (tangentes horizontales douces).
Path smoothPath(List<Offset> o) {
  final p = Path()..moveTo(o.first.dx, o.first.dy);
  for (var i = 1; i < o.length; i++) {
    final a = o[i - 1], b = o[i];
    final before = i > 1 ? o[i - 2] : a;
    final after = i < o.length - 1 ? o[i + 1] : b;
    p.cubicTo(
      a.dx + (b.dx - before.dx) / 6,
      a.dy + (b.dy - before.dy) / 6,
      b.dx - (after.dx - a.dx) / 6,
      b.dy - (after.dy - a.dy) / 6,
      b.dx,
      b.dy,
    );
  }
  return p;
}

/// Prochain RDV dans le style choisi.
class StyledNextAppointment extends StatelessWidget {
  const StyledNextAppointment({
    super.key,
    required this.a,
    required this.o,
    required this.ready,
    required this.questions,
    required this.onTap,
  });
  final Appointment a;
  final PediatricOverview o;
  final int ready;
  final int questions;
  final VoidCallback onTap;

  String get _q => '$questions question${questions > 1 ? 's' : ''} en attente';
  String get _v => 'Vaccin : ${a.prepDone.length}/${vaccinePrep.length} prêt';
  List<String> get _date => frDay(a.scheduledAt).split(' ');

  @override
  Widget build(BuildContext context) => switch (KStyle.current) {
    KStyle.carnet => _carnet(context),
    KStyle.mosaique => _mosaique(context),
    _ => _cocon(context),
  };

  String _when(BuildContext context) =>
      relativeDay(a.scheduledAt, SessionScope.of(context).clock());

  Widget _cocon(BuildContext context) {
    final r = BorderRadius.circular(28);
    Widget pill(IconData i, String t) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(i, size: 16, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            t,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(KColors.accent, Colors.white, 0.10)!,
            Color.lerp(KColors.accent, Colors.black, 0.28)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: KColors.accent.withValues(alpha: 0.32),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 66,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Text(
                            capitalize(_date.first),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF12302F),
                            ),
                          ),
                          Text(
                            '${a.scheduledAt.day}',
                            style: KStyle.current.title(
                              30,
                              color: const Color(0xFF12302F),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Prochain RDV ${_when(context)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_date.last} à ${frTime(a.scheduledAt)}'
                                .replaceFirstMapped(
                                  RegExp('^.'),
                                  (m) => m[0]!.toUpperCase(),
                                ),
                            style: KStyle.current.title(
                              21,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox.square(
                      dimension: 58,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: ready / 100,
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              color: const Color(0xFFFFD27A),
                              backgroundColor: Colors.white24,
                            ),
                          ),
                          Text(
                            '$ready%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${o.whoOf(a)}\n${o.reasonOf(a)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    pill(Icons.help_outline, _q),
                    if (a.withVaccine) pill(Icons.vaccines_outlined, _v),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _carnet(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: KColors.sageDark, width: 3),
          bottom: BorderSide(color: KColors.line),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prochain rendez-vous, ${_when(context)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: KColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(
                '${a.scheduledAt.day}',
                style: KStyle.current.title(88, color: KColors.sageDark),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_date.last, style: KStyle.current.title(24)),
                    Text(
                      '${_date.first} à ${frTime(a.scheduledAt)}',
                      style: KStyle.current.title(24),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      o.whoOf(a),
                      style: TextStyle(fontSize: 14, color: KColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            o.reasonOf(a),
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: ready / 100,
            minHeight: 3,
            color: KColors.sageDark,
            backgroundColor: KColors.line,
          ),
          const SizedBox(height: 8),
          Text(
            ['Prêt à $ready %', _q].join('  ·  '),
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
          if (a.withVaccine)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                _v,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: KColors.important,
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _mosaique(BuildContext context) {
    final r = BorderRadius.circular(26);
    return Material(
      color: KColors.accent,
      borderRadius: r,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -30,
              child: StethoscopeIcon(
                size: 210,
                color: Colors.white.withValues(alpha: 0.13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prochain RDV ${_when(context)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${capitalize(frDay(a.scheduledAt))}\n${frTime(a.scheduledAt)}',
                    style: KStyle.current.title(35, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${o.whoOf(a)}\n${o.reasonOf(a)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _num('$ready%', 'prêt'),
                      _num('$questions', 'question${questions > 1 ? 's' : ''}'),
                      if (a.withVaccine)
                        _num(
                          '${a.prepDone.length}/${vaccinePrep.length}',
                          'vaccin',
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _num(String v, String l) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          v,
          style: KStyle.current.title(25, color: const Color(0xFFFFE58A)),
        ),
        const SizedBox(height: 2),
        Text(l, style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    ),
  );
}

/// « Noter une question pour le pédiatre » dans le style choisi.
class StyledQuestionButton extends StatelessWidget {
  const StyledQuestionButton({super.key, required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final st = KStyle.current;
    final carnet = st == KStyle.carnet;
    final mosaic = st == KStyle.mosaique;
    final shape = carnet
        ? Border(bottom: BorderSide(color: KColors.line)) as ShapeBorder
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(24));
    return Material(
      color: carnet ? Colors.transparent : (mosaic ? st.tint(0) : KColors.card),
      shape: shape,
      elevation: st == KStyle.cocon ? 10 : 0,
      shadowColor: KColors.accent.withValues(alpha: 0.22),
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            carnet ? 0 : 18,
            mosaic ? 18 : 12,
            carnet ? 0 : 12,
            mosaic ? 18 : 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  mosaic
                      ? 'Noter une question\npour le pédiatre'
                      : 'Noter une question pour le pédiatre',
                  style: mosaic || carnet
                      ? st.title(carnet ? 20 : 21)
                      : TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: KColors.ink,
                        ),
                ),
              ),
              Container(
                width: mosaic ? 48 : 40,
                height: mosaic ? 48 : 40,
                decoration: BoxDecoration(
                  color: mosaic ? KColors.ink : KColors.accent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.add,
                  color: mosaic && KColors.dark ? KColors.cream : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
