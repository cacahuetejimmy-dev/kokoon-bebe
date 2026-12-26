/// Le temps qu'il fait, affiché dans le ciel de l'accueil.
enum Sky { soleil, eclaircies, nuages, brume, brouillard, pluie, neige, orage }

extension SkyLabel on Sky {
  String get label => switch (this) {
    Sky.soleil => 'Ciel dégagé',
    Sky.eclaircies => 'Éclaircies',
    Sky.nuages => 'Nuageux',
    Sky.brume => 'Brume',
    Sky.brouillard => 'Brouillard',
    Sky.pluie => 'Pluie',
    Sky.neige => 'Neige',
    Sky.orage => 'Orage',
  };
}

/// Code météo international (WMO) et visibilité en mètres, vers un ciel.
///
/// Réglé sur les relevés de 12 aéroports français (26/12/2026) : une pluie
/// annoncée à 0 mm ne tombe pas, et la visibilité calculée ne dit rien de sûr
/// au-dessus de 1 km (brume vue à tort à Lyon et Strasbourg).
Sky skyOf(int code, double? visibility, {double? mm}) {
  if (mm != null && mm < 0.1 && code >= 51 && code < 95) code = 3;
  if (code >= 95) return Sky.orage;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return Sky.neige;
  if (code >= 51) return Sky.pluie;
  final v = visibility;
  if (code == 45 || code == 48) {
    return v != null && v >= 1000 ? Sky.brume : Sky.brouillard;
  }
  if (v != null && v < 1000) return Sky.brouillard;
  return code <= 1
      ? Sky.soleil
      : code == 2
      ? Sky.eclaircies
      : Sky.nuages;
}

/// Une heure de prévision. [at] est l'heure affichée par une horloge de la
/// ville choisie.
class WeatherHour {
  const WeatherHour({
    required this.at,
    required this.temp,
    required this.felt,
    required this.sky,
    this.rainChance = 0,
    this.rainMm = 0,
    this.gust = 0,
    this.uv = 0,
    this.day = true,
    this.ice = false,
  });
  final DateTime at;

  /// Températures en °C, [felt] tient compte du vent et de l'humidité.
  final double temp, felt;
  final Sky sky;

  /// Risque de pluie en %, quantité en mm, rafales en km/h.
  final double rainChance, rainMm, gust, uv;
  final bool day;

  /// Pluie verglaçante.
  final bool ice;

  /// La même heure, avec le ciel vu par le parent.
  WeatherHour seen(Sky s) => WeatherHour(
    at: at,
    temp: temp,
    felt: felt,
    sky: s,
    gust: gust,
    uv: s == Sky.soleil || s == Sky.eclaircies ? uv : 0,
    day: day,
  );

  bool get wet =>
      sky == Sky.pluie ||
      sky == Sky.orage ||
      (sky != Sky.neige && rainChance >= 50 && rainMm >= 0.2);
}

class City {
  const City(
    this.name,
    this.lat,
    this.lon, {
    this.region = '',
    this.here = false,
  });

  /// La position du téléphone, relue à chaque mise à jour.
  const City.here(this.lat, this.lon)
    : name = 'Ma position',
      region = '',
      here = true;
  final String name, region;
  final double lat, lon;
  final bool here;

  Map<String, Object?> toMap() => {
    'name': name,
    'region': region,
    'lat': lat,
    'lon': lon,
    if (here) 'here': true,
  };

  static City? fromMap(Object? m) => switch (m) {
    {'name': final String n, 'lat': final num a, 'lon': final num o} => City(
      n,
      a.toDouble(),
      o.toDouble(),
      region: m['region'] as String? ?? '',
      here: m['here'] == true,
    ),
    _ => null,
  };
}

class Forecast {
  const Forecast(this.city, this.hours, this.offset);
  final City city;
  final List<WeatherHour> hours;

  /// Décalage horaire de la ville.
  final Duration offset;

  /// Heure de la ville, au même format que [WeatherHour.at].
  DateTime local(DateTime now) {
    final d = now.toUtc().add(offset);
    return DateTime(d.year, d.month, d.day, d.hour, d.minute);
  }

  /// L'heure en cours, null si la prévision est trop ancienne.
  WeatherHour? at(DateTime now) {
    final d = local(now);
    final h = DateTime(d.year, d.month, d.day, d.hour);
    return hours.where((x) => x.at == h).firstOrNull;
  }

  /// Le temps mesuré maintenant remplace la prévision de l'heure en cours :
  /// le ciel affiché doit être celui qu'on voit par la fenêtre.
  static void _useCurrent(List<WeatherHour> hours, Object? now) {
    if (now is! Map) return;
    final at = DateTime.tryParse('${now['time']}');
    final code = now['weather_code'], temp = now['temperature_2m'];
    if (at == null || code is! num || temp is! num) return;
    final i = hours.indexWhere(
      (h) => h.at == DateTime(at.year, at.month, at.day, at.hour),
    );
    if (i < 0) return;
    double or(String key, double other) => switch (now[key]) {
      final num v => v.toDouble(),
      _ => other,
    };
    final h = hours[i];
    hours[i] = WeatherHour(
      at: h.at,
      temp: temp.toDouble(),
      felt: or('apparent_temperature', temp.toDouble()),
      sky: skyOf(
        code.toInt(),
        (now['visibility'] as num?)?.toDouble(),
        mm: (now['precipitation'] as num?)?.toDouble(),
      ),
      rainChance: h.rainChance,
      rainMm: h.rainMm,
      gust: or('wind_gusts_10m', h.gust),
      uv: h.uv,
      day: or('is_day', h.day ? 1 : 0) != 0,
      ice: const {56, 57, 66, 67}.contains(code.toInt()),
    );
  }

  /// Le parent a dit le temps qu'il voit : il vaut pour cette heure et la
  /// suivante, à partir de [since].
  Forecast corrected(Sky sky, DateTime since) {
    final d = local(since);
    final from = DateTime(d.year, d.month, d.day, d.hour);
    final to = from.add(const Duration(hours: 1));
    return Forecast(city, [
      for (final h in hours)
        h.at.isBefore(from) || h.at.isAfter(to) ? h : h.seen(sky),
    ], offset);
  }

  static Forecast? parse(City city, Object? json) {
    if (json is! Map) return null;
    final h = json['hourly'];
    if (h is! Map || h['time'] is! List) return null;
    final times = h['time'] as List;
    double? n(String key, int i) {
      final l = h[key];
      return l is List && i < l.length && l[i] is num
          ? (l[i] as num).toDouble()
          : null;
    }

    final hours = <WeatherHour>[];
    for (var i = 0; i < times.length; i++) {
      final at = DateTime.tryParse('${times[i]}');
      final temp = n('temperature_2m', i);
      final code = n('weather_code', i)?.toInt();
      if (at == null || temp == null || code == null) continue;
      hours.add(
        WeatherHour(
          at: at,
          temp: temp,
          felt: n('apparent_temperature', i) ?? temp,
          sky: skyOf(code, n('visibility', i), mm: n('precipitation', i)),
          rainChance: n('precipitation_probability', i) ?? 0,
          rainMm: n('precipitation', i) ?? 0,
          gust: n('wind_gusts_10m', i) ?? 0,
          uv: n('uv_index', i) ?? 0,
          day: n('is_day', i) != 0,
          ice: const {56, 57, 66, 67}.contains(code),
        ),
      );
    }
    if (hours.isEmpty) return null;
    _useCurrent(hours, json['current']);
    final offset = json['utc_offset_seconds'];
    return Forecast(
      city,
      hours,
      Duration(seconds: offset is num ? offset.toInt() : 0),
    );
  }
}
