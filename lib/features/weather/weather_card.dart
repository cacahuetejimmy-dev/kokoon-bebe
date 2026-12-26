import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../coach/coach.dart';
import '../koko/koko_spot.dart';
import 'baby_scene.dart';
import 'outfit.dart';
import 'weather.dart';
import 'weather_sheet.dart';

/// Trois présentations à comparer ; une seule restera.
enum WeatherLook { carte, ciel, bebe }

WeatherLook weatherLook = WeatherLook.carte;

KGlyph skyGlyph(Sky s, {bool day = true}) => switch (s) {
  Sky.soleil => day ? KGlyph.sun : KGlyph.moon,
  Sky.eclaircies => day ? KGlyph.sunCloud : KGlyph.cloud,
  Sky.nuages => KGlyph.cloud,
  Sky.brume || Sky.brouillard => KGlyph.fog,
  Sky.pluie => KGlyph.rain,
  Sky.neige => KGlyph.snow,
  Sky.orage => KGlyph.storm,
};

int childMonths(Child c, DateTime now) {
  final b = c.birthDate;
  final m = (now.year - b.year) * 12 + now.month - b.month;
  return now.day < b.day ? m - 1 : m;
}

/// Suit la météo : la redemande à l'ouverture, au retour dans l'appli et
/// toutes les 10 minutes (au plus une demande par demi-heure).
class WeatherBuilder extends StatefulWidget {
  const WeatherBuilder({super.key, required this.builder});
  final Widget Function(BuildContext context, Forecast? f) builder;

  @override
  State<WeatherBuilder> createState() => _WeatherBuilderState();
}

class _WeatherBuilderState extends State<WeatherBuilder> {
  Timer? _tick;
  late final _life = AppLifecycleListener(onResume: _refresh);

  void _refresh() {
    if (!mounted) return;
    SessionScope.of(context).weather.refresh().ignore();
  }

  @override
  void initState() {
    super.initState();
    _life; // écoute dès maintenant
    _tick = Timer.periodic(const Duration(minutes: 10), (_) {
      _refresh();
      setState(() {}); // l'heure en cours a pu changer
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = SessionScope.of(context).weather;
    return ListenableBuilder(
      listenable: w,
      builder: (context, _) => widget.builder(context, w.forecast),
    );
  }
}

String degrees(double v) => '${v.round()}°'.replaceFirst('-0°', '0°');

String _title(Outfit o, Child c) => o.tomorrow
    ? 'Demain, pour sortir avec ${c.firstName}'
    : 'Pour sortir avec ${c.firstName}';

/// Carte de l'accueil : comment habiller l'enfant et quoi emporter.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key, required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) => WeatherBuilder(
    builder: (context, f) {
      final s = SessionScope.of(context);
      final now = s.clock();
      final o = f == null
          ? null
          : outfitFor(f, now, ageMonths: childMonths(child, now));
      return CoachTarget(
        id: 'home-meteo',
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: KColors.card,
            borderRadius: BorderRadius.circular(KColors.radius),
            boxShadow: KColors.shadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => o == null
                  ? showCitySheet(context)
                  : showWeatherSheet(context, child: child),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: o == null
                    ? const WeatherInvite()
                    : weatherLook == WeatherLook.bebe
                    ? _baby(o)
                    : _list(o),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _head(Outfit o, {bool icon = true}) => Row(
    children: [
      if (icon) ...[
        KBadge(skyGlyph(o.sky), size: 48),
        const SizedBox(width: 12),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _title(o, child),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: KColors.muted,
              ),
            ),
            const SizedBox(height: 2),
            Text(o.headline, style: kTitle(18)),
          ],
        ),
      ),
      if (icon) ...[const SizedBox(width: 10), _Temp(o)],
    ],
  );

  Widget _list(Outfit o) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _head(o),
      const SizedBox(height: 14),
      WearGrid(o.clothes),
      const SizedBox(height: 12),
      StrollerBox(o),
    ],
  );

  Widget _baby(Outfit o) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _head(o, icon: false),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 11, child: BabyScene(o)),
          const SizedBox(width: 14),
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Temp(o, start: true),
                const SizedBox(height: 8),
                for (final c in o.clothes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Row(
                      children: [
                        KIcon(
                          c.glyph,
                          size: 22,
                          line: KColors.ink,
                          fill: KColors.soft,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.label,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: KColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      StrollerBox(o),
    ],
  );
}

class _Temp extends StatelessWidget {
  const _Temp(this.o, {this.start = false});
  final Outfit o;
  final bool start;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: start
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.end,
    children: [
      Text(degrees(o.now.temp), style: kTitle(28)),
      Text(
        'ressenti ${degrees(o.now.felt)}',
        style: TextStyle(fontSize: 12.5, color: KColors.muted),
      ),
    ],
  );
}

/// Pas encore de ville, ou prévision indisponible.
class WeatherInvite extends StatelessWidget {
  const WeatherInvite({super.key});

  @override
  Widget build(BuildContext context) {
    final w = SessionScope.of(context).weather;
    final city = w.city;
    return Row(
      children: [
        const KBadge(KGlyph.sunCloud, size: 48),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                city == null
                    ? 'Quel temps pour sortir ?'
                    : w.failed
                    ? 'Météo indisponible'
                    : 'Météo de ${city.name}…',
                style: kTitle(18),
              ),
              const SizedBox(height: 3),
              Text(
                city == null
                    ? 'Choisissez votre ville : tenue de bébé et accessoires '
                          'de poussette selon la météo du jour.'
                    : w.failed
                    ? 'Je réessaie dès que la connexion revient.'
                    : 'Un instant.',
                style: TextStyle(fontSize: 13.5, color: KColors.muted),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right, color: KColors.muted),
      ],
    );
  }
}

/// Vêtements, en pastilles côte à côte.
class WearGrid extends StatelessWidget {
  const WearGrid(this.items, {super.key});
  final List<WearItem> items;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final n = (box.maxWidth / (76 * scale)).floor().clamp(2, 7);
      return Wrap(
        runSpacing: 10,
        children: [
          for (final c in items)
            SizedBox(
              width: box.maxWidth / n,
              child: Column(
                children: [
                  KBadge(c.glyph, size: 50),
                  const SizedBox(height: 5),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Text(
                      c.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: KColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// Accessoires de poussette, ou « rien à prévoir » dit clairement.
class StrollerBox extends StatelessWidget {
  const StrollerBox(this.o, {super.key});
  final Outfit o;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: o.stroller.isEmpty ? KColors.soft : KColors.warm,
      borderRadius: BorderRadius.circular(KColors.radius * 0.6),
    ),
    child: o.stroller.isEmpty
        ? Row(
            children: [
              Icon(Icons.check_circle, size: 22, color: KColors.sageDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  o.usesStroller
                      ? 'Poussette : aucun accessoire nécessaire'
                      : 'Rien de plus à emporter',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: KColors.ink,
                  ),
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                o.usesStroller ? 'Pour la poussette' : 'À emporter',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: KColors.important,
                ),
              ),
              for (final a in o.stroller)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      KIcon(
                        a.glyph,
                        size: 28,
                        line: KColors.ink,
                        fill: KColors.card,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: a.label,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: KColors.ink,
                            ),
                            children: [
                              if (a.why.isNotEmpty)
                                TextSpan(
                                  text: ' · ${a.why}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: KColors.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
  );
}

/// Version « ciel » : tout est posé dans l'en-tête, sans carte de plus.
class WeatherInSky extends StatelessWidget {
  const WeatherInSky({super.key, required this.child});
  final Child child;

  @override
  Widget build(BuildContext context) => WeatherBuilder(
    builder: (context, f) {
      final now = SessionScope.of(context).clock();
      final o = f == null
          ? null
          : outfitFor(f, now, ageMonths: childMonths(child, now));
      final r = BorderRadius.circular(KColors.radius);
      return KokoSpot(
        topic: 'meteo',
        child: CoachTarget(
          id: 'home-meteo',
          child: Material(
            color: KColors.card.withValues(alpha: 0.82),
            borderRadius: r,
            child: InkWell(
              borderRadius: r,
              onTap: () => o == null
                  ? showCitySheet(context)
                  : showWeatherSheet(context, child: child),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: o == null
                    ? const WeatherInvite()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(degrees(o.now.temp), style: kTitle(38)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${o.tomorrow ? 'Demain : ' : ''}'
                                  '${o.headline}',
                                  style: kTitle(16.5),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final c in o.clothes) _pill(c, KColors.soft),
                              for (final a in o.stroller)
                                _pill(a, KColors.warm),
                            ],
                          ),
                          if (o.stroller.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                o.usesStroller
                                    ? 'Aucun accessoire de poussette '
                                          'nécessaire'
                                    : 'Rien de plus à emporter',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: KColors.muted,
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
    },
  );

  Widget _pill(WearItem i, Color color) => Container(
    padding: const EdgeInsets.fromLTRB(7, 4, 10, 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        KIcon(i.glyph, size: 21, line: KColors.ink, fill: KColors.card),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            i.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: KColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}
