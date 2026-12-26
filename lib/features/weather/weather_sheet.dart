import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/haptics.dart';
import '../../app/session.dart';
import '../../app/style.dart';
import '../../app/theme.dart';
import '../../core/models/child.dart';
import '../coach/coach.dart';
import 'locate.dart';
import 'outfit.dart';
import 'weather.dart';
import 'weather_card.dart';

Future<void> _sheet(BuildContext context, Widget child) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: KColors.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => child,
    );

/// Détail : heure par heure, tenue, poussette, conseils et leurs sources.
Future<void> showWeatherSheet(BuildContext context, {required Child child}) =>
    _sheet(context, _WeatherSheet(child));

/// Choix de la ville, cherchée par son nom.
Future<void> showCitySheet(BuildContext context) =>
    _sheet(context, const _CitySheet());

class _WeatherSheet extends StatelessWidget {
  const _WeatherSheet(this.child);
  final Child child;

  @override
  Widget build(BuildContext context) => WeatherBuilder(
    builder: (context, f) {
      final now = SessionScope.of(context).clock();
      final o = f == null
          ? null
          : outfitFor(f, now, ageMonths: childMonths(child, now));
      final muted = TextStyle(fontSize: 13, color: KColors.muted);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    f == null
                        ? 'Météo'
                        : '${o?.tomorrow ?? false ? 'Demain' : 'Aujourd’hui'}'
                              '${f.city.here ? ', là où vous êtes' : ' à ${f.city.name}'}',
                    style: kTitle(22),
                  ),
                ),
                CoachTarget(
                  id: 'meteo-ville',
                  child: TextButton.icon(
                    onPressed: () => showCitySheet(context),
                    icon: const Icon(Icons.place_outlined),
                    label: const Text('Lieu'),
                  ),
                ),
              ],
            ),
            if (o == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: WeatherInvite(),
              )
            else ...[
              Text(o.headline, style: TextStyle(color: KColors.muted)),
              const SizedBox(height: 14),
              _Hours(o),
              if (!o.tomorrow) const _Seen(),
              const SizedBox(height: 18),
              Text('Tenue de ${child.firstName}', style: kTitle(17)),
              const SizedBox(height: 10),
              WearGrid(o.clothes),
              const SizedBox(height: 14),
              StrollerBox(o),
              const SizedBox(height: 18),
              Text('Bon à savoir', style: kTitle(17)),
              for (final t in o.tips)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.text,
                        style: TextStyle(fontSize: 14.5, color: KColors.ink),
                      ),
                      Text('Source : ${t.source}', style: muted),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Les vêtements proposés sont des repères de l’appli selon la '
                'température ressentie. Adaptez à votre enfant.',
                style: muted,
              ),
              const SizedBox(height: 6),
              Text(
                [
                  'Météo : Open-Meteo.com (CC BY 4.0)',
                  if (SessionScope.of(context).weather.updatedAt case final d?)
                    'mise à jour ${d.day == now.day ? '' : 'le ${frDayShort(d)} '}à ${frTime(d)}',
                ].join(', '),
                style: muted,
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// La prévision peut se tromper : le parent dit le temps qu'il voit.
class _Seen extends StatelessWidget {
  const _Seen();

  @override
  Widget build(BuildContext context) {
    final w = SessionScope.of(context).weather;
    return ListenableBuilder(
      listenable: w,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Un autre temps chez vous ?',
              style: TextStyle(fontWeight: FontWeight.w800, color: KColors.ink),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final s in const [
                  Sky.soleil,
                  Sky.nuages,
                  Sky.pluie,
                  Sky.brume,
                  Sky.brouillard,
                  Sky.neige,
                ])
                  ChoiceChip(
                    label: Text(s == Sky.soleil ? 'Soleil' : s.label),
                    selected: w.seen == s,
                    onSelected: (on) {
                      Haptics.tap(context);
                      w.correct(on ? s : null);
                    },
                  ),
              ],
            ),
            if (w.seen != null)
              Text(
                'Le ciel et la tenue suivent votre choix pendant une heure.',
                style: TextStyle(fontSize: 13, color: KColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}

class _Hours extends StatelessWidget {
  const _Hours(this.o);
  final Outfit o;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final h in o.hours)
          Container(
            width: 62,
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: KColors.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Text(
                  '${h.at.hour} h',
                  style: TextStyle(fontSize: 13, color: KColors.muted),
                ),
                const SizedBox(height: 5),
                KIcon(
                  skyGlyph(h.sky, day: h.day),
                  size: 28,
                  line: KColors.ink,
                  fill: KColors.soft,
                ),
                const SizedBox(height: 5),
                Text(degrees(h.temp), style: kTitle(17)),
                Text(
                  '${h.rainChance.round()} %',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: h.wet ? KColors.sageDark : KColors.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _CitySheet extends StatefulWidget {
  const _CitySheet();

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  Timer? _wait;
  List<City> _found = const [];
  String _asked = '';
  bool _busy = false, _failed = false;

  /// Position en cours de lecture, ou ce qui l'a empêchée.
  bool _locating = false;
  String? _refused;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  Future<void> _here() async {
    setState(() {
      _locating = true;
      _refused = null;
    });
    String? refused;
    try {
      await SessionScope.of(context).weather.usePosition();
    } on LocateException catch (e) {
      refused = e.message;
    } catch (_) {
      refused = 'Position introuvable pour le moment. Tapez votre ville.';
    }
    if (!mounted) return;
    if (refused == null) {
      Haptics.success(context);
      Navigator.of(context).pop();
    } else {
      setState(() {
        _locating = false;
        _refused = refused;
      });
    }
  }

  void _type(String v) {
    _wait?.cancel();
    _asked = v.trim();
    if (_asked.length < 2) {
      setState(() {
        _found = const [];
        _busy = _failed = false;
      });
      return;
    }
    setState(() => _busy = true);
    _wait = Timer(const Duration(milliseconds: 450), () => _search(_asked));
  }

  Future<void> _search(String name) async {
    List<City>? list;
    try {
      list = await SessionScope.of(context).weather.search(name);
    } catch (_) {
      // Hors connexion : dit à l'écran.
    }
    // Une frappe plus récente remplace cette réponse.
    if (!mounted || name != _asked) return;
    setState(() {
      _busy = false;
      _failed = list == null;
      _found = list ?? const [];
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      18,
      20,
      18,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Où êtes-vous ?', style: kTitle(22)),
          const SizedBox(height: 12),
          CoachTarget(
            id: 'meteo-ici',
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: _locating ? null : _here,
              icon: _locating
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(Icons.my_location),
              label: Text(
                _locating ? 'Je cherche…' : 'Utiliser ma position',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          if (_refused case final r?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                r,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: KColors.alert,
                ),
              ),
            ),
          const SizedBox(height: 14),
          CoachTarget(
            id: 'meteo-champ',
            child: TextField(
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Ou tapez votre ville',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _type,
            ),
          ),
          const SizedBox(height: 8),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_failed)
            const ListTile(title: Text('Pas de connexion, réessayez plus tard'))
          else if (_asked.length >= 2 && _found.isEmpty)
            const ListTile(title: Text('Aucune ville trouvée')),
          for (final c in _busy ? const <City>[] : _found)
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(
                c.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: c.region.isEmpty ? null : Text(c.region),
              onTap: () {
                Haptics.success(context);
                SessionScope.of(context).weather.setCity(c).ignore();
                Navigator.of(context).pop();
              },
            ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Gardé sur ce téléphone. Le service météo reçoit seulement une '
              'position arrondie à 1 km environ, rien sur votre enfant.',
              style: TextStyle(fontSize: 13, color: KColors.muted),
            ),
          ),
        ],
      ),
    ),
  );
}
