import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/features/weather/outfit.dart';
import 'package:kokoon_bebe/features/weather/weather.dart';
import 'package:kokoon_bebe/features/weather/weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Essai avec les vraies prévisions : le code de l'appli, sans rien simuler.
void main() {
  test('vraie météo', () async {
    SharedPreferences.setMockInitialValues({});
    final w = WeatherService(await SharedPreferences.getInstance(), DateTime.now);
    final found = await w.search('Nantes');
    final lines = <String>['recherche=${found.take(3).map((c) => '${c.name}/${c.region}/${c.lat}/${c.lon}').join(' ; ')}'];
    for (final (n, a, o) in const [
      ('LFRS', 47.15, -1.61), ('LFPO', 48.72, 2.38), ('LFML', 43.44, 5.22),
      ('LFST', 48.54, 7.63), ('LFRB', 48.45, -4.42), ('LFLL', 45.73, 5.08),
      ('LFQQ', 50.57, 3.10), ('LFBD', 44.83, -0.70), ('LFBO', 43.63, 1.37),
      ('LFMN', 43.66, 7.21), ('LFLB', 45.64, 5.88), ('LFRN', 48.07, -1.73),
    ]) {
      await w.setCity(City(n, a, o));
      final f = w.forecast;
      if (f == null) { lines.add('$n ECHEC'); continue; }
      final now = DateTime.now();
      final h = f.at(now)!;
      final fit = outfitFor(f, now, ageMonths: 4)!;
      lines.add('$n ${h.at.hour}h ${h.sky.name} ${h.temp}/${h.felt} raf=${h.gust} jour=${h.day} | ${fit.headline} | ${[...fit.clothes, ...fit.stroller].map((c) => c.label).join(',')} | ${fit.hours.map((x) => '${x.at.hour}${x.sky.name.substring(0, 3)}${x.temp.round()}p${x.rainChance.round()}').join(' ')}');
    }
    for (var i = 0; i < lines.length; i += 3) {
      // ignore: avoid_print
      print('::notice::${lines.skip(i).take(3).join(' ## ')}');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
