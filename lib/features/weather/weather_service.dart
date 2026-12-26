import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'locate.dart';
import 'weather.dart';

/// Météo là où est le téléphone, ou dans la ville choisie (Open-Meteo,
/// gratuit pour un usage non commercial, sans compte). Seules les
/// coordonnées partent, arrondies à environ 1 km : rien sur l'enfant ni sur la famille.
///
/// La dernière prévision est gardée : elle sert encore hors connexion.
class WeatherService extends ChangeNotifier {
  WeatherService(
    this._p,
    this._clock, {
    this._client,
    this._locate = locatePhone,
  });
  final Future<(double, double)> Function({required bool ask}) _locate;
  final SharedPreferences _p;
  final DateTime Function() _clock;
  final http.Client? _client;

  static const _cityKey = 'meteo:ville', _lastKey = 'meteo:derniere';
  static const _fresh = Duration(minutes: 15);

  bool _loaded = false;
  bool _busy = false;
  City? _city;
  Forecast? _forecast;
  DateTime? _at;

  /// La dernière demande a échoué et il n'y a rien à montrer.
  bool failed = false;

  /// Prévision d'exemple (démo) : aucune demande n'est envoyée.
  bool _sample = false;

  City? get city {
    _load();
    return _city;
  }

  Forecast? get forecast {
    _load();
    final f = _forecast, s = seen;
    return f == null || s == null ? f : f.corrected(s, _seenAt!);
  }

  Sky? _seen;
  DateTime? _seenAt;

  /// Le ciel corrigé par le parent, tant qu'il est récent.
  Sky? get seen {
    final at = _seenAt;
    return at != null && _clock().difference(at) < const Duration(hours: 1)
        ? _seen
        : null;
  }

  /// « Chez moi il pleut » ; null revient à la prévision.
  void correct(Sky? sky) {
    _seen = sky;
    _seenAt = sky == null ? null : _clock();
    notifyListeners();
  }

  /// Heure de la dernière mise à jour, sur ce téléphone.
  DateTime? get updatedAt {
    _load();
    return _at;
  }

  void useSample(Forecast f) {
    _loaded = _sample = true;
    _city = f.city;
    _forecast = f;
    notifyListeners();
  }

  void _load() {
    if (_loaded) return;
    _loaded = true;
    try {
      _city = City.fromMap(jsonDecode(_p.getString(_cityKey) ?? 'null'));
      final last = jsonDecode(_p.getString(_lastKey) ?? 'null');
      if (_city != null && last is Map) {
        _forecast = Forecast.parse(_city!, last['data']);
        _at = DateTime.tryParse('${last['at']}');
      }
    } on FormatException {
      // Réglage illisible : la ville sera redemandée.
    }
  }

  /// Suit la position du téléphone. Lève une [LocateException] si elle est
  /// refusée ou coupée : la ville d'avant reste alors choisie.
  Future<void> usePosition() async {
    final (lat, lon) = await _locate(ask: true);
    await setCity(City.here(lat, lon));
  }

  /// Le téléphone a pu bouger. Sans réponse, la dernière position reste.
  Future<void> _follow() async {
    final old = _city;
    if (old == null || !old.here) return;
    try {
      final (a, o) = await _locate(ask: false);
      final c = City.here(_round(a), _round(o));
      if (!identical(old, _city) || (c.lat == old.lat && c.lon == old.lon)) {
        return;
      }
      _city = c;
      _forecast = null;
      _at = null;
      await _p.setString(_cityKey, jsonEncode(c.toMap()));
      await _p.remove(_lastKey);
      notifyListeners();
    } catch (_) {
      // Position indisponible pour l'instant.
    }
  }

  static double _round(double v) => (v * 100).round() / 100;

  Future<void> setCity(City c) async {
    _load();
    _seen = _seenAt = null;
    _city = City(
      c.name,
      _round(c.lat),
      _round(c.lon),
      region: c.region,
      here: c.here,
    );
    _forecast = null;
    _at = null;
    _sample = false;
    await _p.setString(_cityKey, jsonEncode(_city!.toMap()));
    await _p.remove(_lastKey);
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    if (city == null || _busy || _sample) return;
    final at = _at;
    if (at != null && _clock().difference(at).abs() < _fresh) return;
    _busy = true;
    // Juste après [usePosition], la position vient d'être lue.
    if (at != null) await _follow();
    final c = _city!;
    try {
      final data = await _get('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${c.lat}',
        'longitude': '${c.lon}',
        'hourly':
            'temperature_2m,apparent_temperature,precipitation_probability,'
            'precipitation,weather_code,visibility,wind_gusts_10m,uv_index,'
            'is_day',
        'current':
            'temperature_2m,apparent_temperature,weather_code,visibility,'
            'precipitation,wind_gusts_10m,is_day',
        'timezone': 'auto',
        'forecast_days': '2',
      });
      final f = Forecast.parse(c, data);
      if (f == null) throw const FormatException('prévision illisible');
      // La ville a changé pendant la demande : on oublie cette réponse.
      if (!identical(c, _city)) return;
      _forecast = f;
      _at = _clock();
      failed = false;
      await _p.setString(
        _lastKey,
        jsonEncode({'at': _at!.toIso8601String(), 'data': data}),
      );
    } catch (_) {
      // Hors connexion ou service en panne : la dernière prévision reste.
      failed = _forecast == null;
    } finally {
      _busy = false;
      notifyListeners();
      if (!identical(c, _city)) refresh().ignore();
    }
  }

  /// Villes correspondant à [name] ; lève une erreur hors connexion.
  Future<List<City>> search(String name) async {
    if (name.trim().length < 2) return const [];
    final data = await _get('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name.trim(),
      'count': '8',
      'language': 'fr',
      'format': 'json',
    });
    final list = data is Map ? data['results'] : null;
    return [
      if (list is List)
        for (final r in list)
          if (r case {
            'name': final String n,
            'latitude': final num a,
            'longitude': final num o,
          })
            City(
              n,
              a.toDouble(),
              o.toDouble(),
              region: [
                r['admin2'] ?? r['admin1'],
                r['country'],
              ].nonNulls.join(', '),
            ),
    ];
  }

  Future<Object?> _get(String host, String path, Map<String, String> q) async {
    final uri = Uri.https(host, path, q);
    final r = await (_client == null ? http.get(uri) : _client.get(uri))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) throw http.ClientException('${r.statusCode}', uri);
    return jsonDecode(utf8.decode(r.bodyBytes));
  }
}
