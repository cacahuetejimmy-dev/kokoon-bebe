import 'dart:math' as math;

import '../../app/style.dart';
import 'weather.dart';

/// Un vêtement ou un accessoire à prévoir.
class WearItem {
  const WearItem(this.glyph, this.label, [this.why = '']);
  final KGlyph glyph;
  final String label;
  final String why;
}

/// Un conseil et l'organisme qui le donne.
class WearTip {
  const WearTip(this.text, this.source);
  final String text, source;
}

const _froid = 'sante.fr, protéger son enfant du grand froid';
const _extremes = 'Santé publique France, 1000 premiers jours (sante.fr)';
const _soleil = 'Institut national du cancer (sante.fr)';
const _quebec = 'Institut national de santé publique du Québec';
const _neuchatel =
    'Service de la santé publique, canton de Neuchâtel (Suisse), canicule '
    'et bébés';

/// Comment habiller l'enfant pour sortir, et quoi prendre pour la poussette.
///
/// Les paliers de température sont des repères de l'appli, pas une règle
/// médicale : l'écran invite toujours à vérifier la nuque et à adapter.
class Outfit {
  const Outfit({
    required this.tomorrow,
    required this.now,
    required this.hours,
    required this.headline,
    required this.clothes,
    required this.stroller,
    required this.usesStroller,
    required this.tips,
    required this.stayIn,
  });

  /// Le soir, le conseil prépare la sortie du lendemain matin.
  final bool tomorrow;

  /// Première heure de la sortie, et toutes celles prises en compte.
  final WeatherHour now;
  final List<WeatherHour> hours;
  final String headline;
  final List<WearItem> clothes;

  /// Vide : aucun accessoire nécessaire.
  final List<WearItem> stroller;

  /// À partir de 3 ans, les accessoires sont ceux d'un enfant qui marche.
  final bool usesStroller;
  final List<WearTip> tips;

  /// Conditions où il vaut mieux repousser la sortie.
  final bool stayIn;

  /// Le temps qui commande le conseil : la pluie de l'après-midi passe devant
  /// le soleil de maintenant.
  Sky get sky {
    for (final k in const [
      Sky.orage,
      Sky.neige,
      Sky.pluie,
      Sky.brouillard,
      Sky.brume,
    ]) {
      if (hours.any((h) => h.sky == k)) return k;
    }
    return now.sky;
  }

  bool has(KGlyph g) =>
      clothes.any((x) => x.glyph == g) || stroller.any((x) => x.glyph == g);
}

/// Conseil pour la journée : de maintenant à 19 h, et le lendemain de 8 h à
/// 19 h quand la journée est finie. null si la prévision ne va pas jusque-là.
Outfit? outfitFor(Forecast f, DateTime clock, {required int ageMonths}) {
  final t = f.local(clock);
  final tomorrow = t.hour >= 19;
  final from = tomorrow
      ? DateTime(t.year, t.month, t.day + 1, 8)
      : DateTime(t.year, t.month, t.day, math.max(t.hour, 6));
  final to = DateTime(from.year, from.month, from.day, 19);
  final hours = f.hours
      .where((h) => !h.at.isBefore(from) && !h.at.isAfter(to))
      .toList();
  if (hours.isEmpty) return null;

  // Les couches suivent les trois prochaines heures ; les accessoires, toute
  // la journée.
  final soon = hours.take(3).map((h) => h.felt);
  final low = soon.reduce(math.min), high = soon.reduce(math.max);
  final felt = high >= 25 ? high : low;
  final hottest = hours.map((h) => h.felt).reduce(math.max);
  final uv = hours.map((h) => h.uv).reduce(math.max);
  final wind = hours.map((h) => h.gust).reduce(math.max) >= 50;
  WeatherHour? first(bool Function(WeatherHour) test) =>
      hours.where(test).firstOrNull;
  final wet = first((h) => h.wet);
  final snow = first((h) => h.sky == Sky.neige);
  final fog = first((h) => h.sky == Sky.brouillard || h.sky == Sky.brume);
  final storm = first((h) => h.sky == Sky.orage);
  final ice = first((h) => h.ice);
  final sunny = uv >= 3;
  final heat = hottest >= 28;
  final baby = ageMonths < 24;
  final walks = ageMonths >= 36;
  final cold = felt < 10;
  final freezing = felt <= -5;

  String when(WeatherHour h) =>
      h == hours.first ? 'dès la sortie' : 'vers ${h.at.hour} h';

  final under = baby ? 'Body' : 'T-shirt';
  final clothes = <WearItem>[
    if (felt >= 28)
      WearItem(KGlyph.body, '$under léger', 'ample et clair')
    else if (felt >= 22)
      WearItem(KGlyph.body, '$under manches courtes')
    else
      WearItem(KGlyph.body, '$under manches longues'),
    if (felt < 28)
      WearItem(
        KGlyph.trousers,
        felt >= 22
            ? 'Bas léger'
            : cold
            ? 'Bas chaud'
            : 'Pantalon',
      ),
    if (felt < 22)
      WearItem(
        KGlyph.cardigan,
        felt < 10 ? 'Gilet chaud' : 'Gilet',
        felt >= 16 ? 'à enlever si besoin' : '',
      ),
    if (felt < 16 && felt >= 10) const WearItem(KGlyph.coat, 'Veste'),
    if (cold)
      ageMonths < 12
          ? const WearItem(KGlyph.suit, 'Combinaison', 'à sa taille')
          : const WearItem(KGlyph.coat, 'Manteau chaud'),
    if (cold) const WearItem(KGlyph.beanie, 'Bonnet'),
    if (felt < 6) const WearItem(KGlyph.mittens, 'Moufles'),
    if (cold && ageMonths < 12)
      const WearItem(KGlyph.booties, 'Chaussons chauds'),
    if (ageMonths >= 12 && (wet != null || snow != null))
      const WearItem(KGlyph.boots, 'Bottes'),
    if (sunny && !cold)
      const WearItem(KGlyph.sunhat, 'Chapeau', 'à larges bords'),
  ];

  final stroller = <WearItem>[
    if (wet != null || snow != null)
      walks
          ? WearItem(KGlyph.coat, 'Imperméable', when((wet ?? snow)!))
          : WearItem(
              KGlyph.rainCover,
              'Habillage pluie',
              '${snow != null && wet == null ? 'neige' : 'pluie'} '
                  '${when((wet ?? snow)!)}',
            ),
    if (cold && !walks)
      const WearItem(KGlyph.footmuff, 'Chancelière', 'ou couverture bordée'),
    if (sunny && !walks && !wind)
      const WearItem(KGlyph.parasol, 'Ombrelle', 'jamais un linge'),
    if (heat) const WearItem(KGlyph.water, 'Eau', 'et brumisateur'),
    if (fog != null)
      WearItem(
        KGlyph.light,
        'Lumière',
        '${fog.sky.label.toLowerCase()}, '
            'pour être vus',
      ),
  ];

  final tips = <WearTip>[
    if (freezing)
      const WearTip(
        'Il fait vraiment très froid : mieux vaut éviter de sortir avec un '
        'bébé.',
        _froid,
      ),
    if (cold)
      const WearTip(
        'Plusieurs vêtements superposés, et bien couvrir la tête, les mains '
        'et les pieds.',
        _froid,
      ),
    if (cold && !walks)
      const WearTip(
        'Par grand froid, la poussette ou le landau plutôt que le '
        'porte-bébé, qui peut comprimer les jambes.',
        _froid,
      ),
    if (heat)
      const WearTip(
        'Aux heures chaudes, on reste au frais : sortez avant 11 h ou après '
        '21 h.',
        _extremes,
      ),
    if (heat && !walks)
      const WearTip(
        'Ne couvrez pas la poussette d’une couverture, même contre le '
        'soleil : la température y monte vite.',
        _quebec,
      ),
    if (sunny && !walks)
      const WearTip('Une ombrelle, et non un linge.', _neuchatel),
    if (sunny && ageMonths < 36)
      const WearTip(
        'Avant 3 ans, pas d’exposition au soleil : restez à l’ombre.',
        _soleil,
      )
    else if (sunny)
      const WearTip(
        'Vêtements longs et amples, chapeau à bords larges et lunettes de '
        'soleil avec filtre anti-UV.',
        _soleil,
      ),
    if (wind && !walks)
      const WearTip(
        'Le vent gêne les bébés : relevez la capote de la poussette.',
        _quebec,
      ),
    const WearTip(
      'Touchez sa nuque : elle ne doit pas être mouillée. Si elle l’est, '
      'enlevez une couche.',
      _quebec,
    ),
  ];

  final day = tomorrow ? 'demain' : 'aujourd’hui';
  final headline = storm != null
      ? 'Orage prévu ${when(storm)}, attendez qu’il passe'
      : ice != null
      ? 'Risque de verglas ${when(ice)}, évitez de sortir'
      : freezing
      ? 'Trop froid pour une longue sortie'
      : heat
      ? 'Grosse chaleur $day, sortez tôt ou tard'
      : snow != null
      ? 'Neige ${when(snow)}, on couvre bien'
      : wet != null
      ? 'Pluie ${when(wet)}, prenez '
            '${walks ? 'l’imperméable' : 'l’habillage pluie'}'
      : fog != null
      ? '${fog.sky.label} ${when(fog)}, soyez visibles'
      : cold
      ? 'Il fait froid, on superpose'
      : sunny
      ? 'Du soleil, on reste à l’ombre'
      : felt >= 22
      ? 'Il fait bon, tenue légère'
      : 'Temps calme pour sortir';

  return Outfit(
    tomorrow: tomorrow,
    now: hours.first,
    hours: hours,
    headline: headline,
    clothes: clothes,
    stroller: stroller,
    usesStroller: !walks,
    tips: tips,
    stayIn: storm != null || ice != null || freezing,
  );
}
