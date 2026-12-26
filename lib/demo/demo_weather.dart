import 'dart:math' as math;

import '../features/weather/weather.dart';

/// Prévision d'exemple pour la démo : deux jours du même temps.
Forecast demoWeather(Sky sky, DateTime now) {
  final (double base, double uv) = switch (sky) {
    Sky.soleil => (25, 7),
    Sky.eclaircies => (17, 2),
    Sky.nuages => (13, 1),
    Sky.brume => (11, 1),
    Sky.brouillard => (6, 0),
    Sky.pluie => (10, 1),
    Sky.neige => (-1, 0),
    Sky.orage => (21, 2),
  };
  return Forecast(
    const City('Nantes', 47.22, -1.55, region: 'Loire-Atlantique, France'),
    [
      for (var h = 0; h < 48; h++)
        () {
          final at = DateTime(now.year, now.month, now.day, h);
          final sun = math.sin((at.hour - 8) / 14 * math.pi);
          final temp = base + 4 * sun;
          final wet = sky == Sky.pluie || sky == Sky.orage;
          return WeatherHour(
            at: at,
            temp: temp,
            felt: temp - (base < 12 ? 2 : 0),
            sky: sky,
            rainChance: wet ? 85 : 5,
            rainMm: wet ? 1.2 : 0,
            gust: wet ? 35 : 15,
            uv: math.max(0, uv * sun),
            day: at.hour >= 8 && at.hour < 20,
          );
        }(),
    ],
    now.timeZoneOffset,
  );
}
