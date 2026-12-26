import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/landscape.dart';
import '../../app/person_pill.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../../core/models/pediatric.dart';
import '../agenda/agenda_logic.dart';
import '../agenda/appointment_screen.dart';
import '../settings/settings_screen.dart';
import '../weather/weather.dart';
import '../weather/weather_sky.dart';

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
    this.weather,
    this.below,
  });
  final List<Child> kids;
  final Child current;
  final bool pending;
  final ValueChanged<String> onSelect;

  /// Le temps qu'il fait ; null : le ciel suit seulement l'heure.
  final WeatherHour? weather;

  /// Posé dans le ciel, sous le prénom.
  final Widget? below;

  String _hello(DateTime now) =>
      now.hour < 5 || now.hour >= 18 ? 'Bonsoir' : 'Bonjour';

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final now = s.clock();
    final top = MediaQuery.of(context).padding.top;
    if (Land.of(context)) return _landscape(context, now, top);
    // Hauteur libre : l'en-tête suit la taille du texte choisie.
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 262 + top),
      child: _sky(
        now,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            top + 14,
            16,
            below == null ? 72 : 52,
          ),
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
              Text('${_hello(now)} ${s.me.label}', style: kTitle(31)),
              const SizedBox(height: 18),
              Row(
                children: [
                  _medal(current, true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(current.firstName, style: kTitle(22)),
                        const SizedBox(height: 3),
                        Text(
                          current.ageLabel(now),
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
                  _others(),
                ],
              ),
              if (below case final b?) ...[
                const SizedBox(height: 14),
                Padding(padding: const EdgeInsets.only(right: 4), child: b),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Les autres enfants ; à partir de trois, ils défilent.
  Widget _others() => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 124),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final k in kids)
            if (k.id != current.id)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _medal(k, false),
              ),
        ],
      ),
    ),
  );

  /// Téléphone couché : tout sur une ligne, l'écran est bas.
  Widget _landscape(BuildContext context, DateTime now, double top) => _sky(
    now,
    child: Padding(
      padding: EdgeInsets.fromLTRB(16, top + 10, 12, 24),
      child: Row(
        children: [
          _medal(current, true, size: 52),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_hello(now)} ${SessionScope.of(context).me.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kTitle(20),
                ),
                const SizedBox(height: 3),
                Text(
                  '${current.firstName} · ${current.ageLabel(now)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: KColors.ink,
                  ),
                ),
              ],
            ),
          ),
          _others(),
          const SizedBox(width: 8),
          const PersonPill(),
        ],
      ),
    ),
  );

  /// Le ciel, le temps qu'il fait en mouvement, puis les collines.
  Widget _sky(DateTime now, {required Widget child}) {
    final hour = now.hour + now.minute / 60;
    final w = weather;
    if (w == null) {
      return CustomPaint(
        painter: _SkyPainter(hour, KColors.accent),
        child: child,
      );
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _SkyPainter(
              hour,
              KColors.accent,
              sky: w.sky,
              hills: false,
            ),
          ),
        ),
        Positioned.fill(
          child: WeatherSky(sky: w.sky, day: w.day),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _SkyPainter(hour, KColors.accent, sky: w.sky, air: false),
          ),
        ),
        child,
      ],
    );
  }

  Widget _medal(Child k, bool on, {double size = 76}) => Semantics(
    button: true,
    selected: on,
    label: k.firstName,
    child: GestureDetector(
      onTap: () => onSelect(k.id),
      child: Container(
        width: on ? size : 52,
        height: on ? size : 52,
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
          style: kTitle(
            on ? size * 0.42 : 20,
            color: on ? Colors.white : KColors.sageDark,
          ),
        ),
      ),
    ),
  );
}

/// Le ciel suit l'heure : aube, plein jour, soir. Collines à la couleur
/// principale.
class _SkyPainter extends CustomPainter {
  _SkyPainter(
    this.hour,
    this.accent, {
    this.sky,
    this.air = true,
    this.hills = true,
  });

  /// Avec la météo, le soleil et la lune sont dessinés par [WeatherSky].
  final Sky? sky;

  /// Ce qui est peint : l'air, les collines, ou les deux.
  final bool air, hills;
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
    // Le temps grise plus ou moins le ciel, toujours assez clair pour lire.
    if (sky case final k?) {
      final (Color grey, double part) = switch (k) {
        Sky.soleil => (const Color(0xFF9AD8F2), 0.35),
        Sky.eclaircies => (const Color(0xFFB4D6E4), 0.45),
        Sky.nuages => (const Color(0xFFBECAD2), 0.7),
        Sky.brume => (const Color(0xFFD5DEDF), 0.7),
        Sky.brouillard => (const Color(0xFFD9DEDF), 0.9),
        Sky.pluie => (const Color(0xFFA5BCCB), 0.8),
        Sky.neige => (const Color(0xFFC3D6E6), 0.8),
        Sky.orage => (const Color(0xFFA3AEC4), 0.9),
      };
      final deep = KColors.dark ? Color.lerp(grey, Colors.black, 0.68)! : grey;
      high = Color.lerp(high, deep, part)!;
      if (k.index > Sky.eclaircies.index) {
        low = Color.lerp(low, Color.lerp(deep, KColors.cream, 0.6), part)!;
      }
    }
    if (air) {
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
    }
    if (sky == null) _sun(canvas, size, evening);
    if (!hills) return;
    // Les collines gardent leur taille quand le ciel s'agrandit.
    final span = math.min(size.height, 320.0);
    double at(double y) => size.height - span * (1 - y);
    Path hill(double y0, double y1, double y2) => Path()
      ..moveTo(0, at(y0))
      ..cubicTo(
        size.width * 0.3,
        at(y1),
        size.width * 0.62,
        at(y2),
        size.width,
        at(y0),
      )
      ..lineTo(size.width, size.height + 1)
      ..lineTo(0, size.height + 1)
      ..close();
    // Neige sur les collines, ou collines noyées dans le brouillard.
    final (Color veil, double part) = switch (sky) {
      Sky.neige => (Colors.white, KColors.dark ? 0.45 : 0.8),
      Sky.brouillard => (high, 0.75),
      Sky.brume => (high, 0.4),
      _ => (high, 0.0),
    };
    Color ground(double depth) =>
        Color.lerp(Color.lerp(high, accent, depth), veil, part)!;
    canvas
      ..drawPath(hill(0.80, 0.66, 0.98), Paint()..color = ground(0.30))
      ..drawPath(hill(0.90, 1.02, 0.76), Paint()..color = ground(0.08))
      ..drawPath(hill(0.97, 0.90, 1.0), Paint()..color = KColors.cream);
  }

  void _sun(Canvas canvas, Size size, bool evening) {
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
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.hour != hour || old.accent != accent || old.sky != sky;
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

  String _when(BuildContext context) =>
      relativeDay(a.scheduledAt, SessionScope.of(context).clock());

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(KColors.radius);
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
          Flexible(
            child: Text(
              t,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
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
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                capitalize(_date.first),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF12302F),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            '${a.scheduledAt.day}',
                            style: kTitle(30, color: const Color(0xFF12302F)),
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
                            style: kTitle(21, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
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
}

/// « Noter une question pour le pédiatre » dans le style choisi.
class StyledQuestionButton extends StatelessWidget {
  const StyledQuestionButton({super.key, required this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Noter une question pour le pédiatre',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: KColors.ink,
                ),
              ),
            ),
            CircleAvatar(
              radius: 20,
              backgroundColor: KColors.accent,
              child: const Icon(Icons.add, color: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}
