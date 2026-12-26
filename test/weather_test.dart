import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kokoon_bebe/app/app.dart';
import 'package:kokoon_bebe/app/style.dart';
import 'package:kokoon_bebe/demo/demo_session.dart';
import 'package:kokoon_bebe/demo/demo_weather.dart';
import 'package:kokoon_bebe/features/weather/locate.dart';
import 'package:kokoon_bebe/features/weather/outfit.dart';
import 'package:kokoon_bebe/features/weather/weather.dart';
import 'package:kokoon_bebe/features/coach/coach.dart';
import 'package:kokoon_bebe/features/koko/koko_nav.dart';
import 'package:kokoon_bebe/features/weather/weather_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_clock.dart';

const _city = City('Nantes', 47.2184, -1.5536);
final _day = DateTime(2026, 12, 29);

/// Une journée où chaque heure est décrite par [f].
Forecast _forecast(WeatherHour Function(DateTime at) f) => Forecast(_city, [
  for (var h = 0; h < 48; h++) f(_day.add(Duration(hours: h))),
], _day.timeZoneOffset);

Forecast _same(double felt, {Sky sky = Sky.nuages, double uv = 0}) => _forecast(
  (at) => WeatherHour(at: at, temp: felt, felt: felt, sky: sky, uv: uv),
);

Outfit _at(Forecast f, int hour, {int months = 4}) =>
    outfitFor(f, _day.add(Duration(hours: hour)), ageMonths: months)!;

/// Réponse au format d'Open-Meteo.
Map<String, Object?> _json({int code = 61, double temp = 8}) => {
  'utc_offset_seconds': 3600,
  'hourly': {
    'time': [
      for (var h = 0; h < 48; h++)
        _day.add(Duration(hours: h)).toIso8601String().substring(0, 16),
    ],
    'temperature_2m': List.filled(48, temp),
    'apparent_temperature': List.filled(48, temp - 2),
    'weather_code': List.filled(48, code),
    'visibility': List<double?>.filled(48, null),
    'precipitation_probability': List.filled(48, 90),
    'precipitation': List.filled(48, 0.8),
    'wind_gusts_10m': List.filled(48, 20.0),
    'uv_index': List.filled(48, 0.3),
    'is_day': List.filled(48, 1),
  },
};

void main() {
  test('chaque code météo donne un ciel', () {
    expect(skyOf(0, 20000), Sky.soleil);
    expect(skyOf(2, null), Sky.eclaircies);
    expect(skyOf(3, null), Sky.nuages);
    expect(skyOf(45, 300), Sky.brouillard);
    expect(skyOf(45, 2500), Sky.brume);
    expect(skyOf(3, 3000), Sky.nuages);
    expect(skyOf(61, 3000), Sky.pluie);
    expect(skyOf(81, null), Sky.pluie);
    expect(skyOf(73, null), Sky.neige);
    expect(skyOf(86, null), Sky.neige);
    expect(skyOf(95, null), Sky.orage);
  });

  test('le ciel est celui relevé par les aéroports, 26/12/2026 à 11 h 30', () {
    // Paris (bruine) et Bordeaux (brume) manquent : le service ne les voyait
    // pas, d'où la correction par le parent.
    for (final (station, code, visibility, mm, seen) in const [
      ('LFRS', 3, 31700.0, 0.0, Sky.nuages),
      ('LFML', 0, 44140.0, 0.0, Sky.soleil),
      ('LFST', 3, 1140.0, 0.0, Sky.nuages),
      ('LFRB', 3, 32900.0, 0.0, Sky.nuages),
      ('LFLL', 3, 3200.0, 0.0, Sky.nuages),
      ('LFQQ', 3, 50000.0, 0.0, Sky.nuages),
      ('LFBO', 3, 100.0, 0.0, Sky.brouillard),
      ('LFMN', 0, 39440.0, 0.0, Sky.soleil),
      ('LFLB', 51, 28660.0, 0.0, Sky.nuages),
      ('LFRN', 3, 32340.0, 0.0, Sky.nuages),
    ]) {
      expect(skyOf(code, visibility, mm: mm), seen, reason: station);
    }
  });

  test('temps calme : aucun accessoire de poussette', () {
    final o = _at(_same(15), 10);
    expect(o.stroller, isEmpty);
    expect(o.has(KGlyph.cardigan), isTrue);
    expect(o.has(KGlyph.beanie), isFalse);
  });

  test('froid : couches, bonnet, moufles et chancelière', () {
    final o = _at(_same(2), 10);
    expect(o.has(KGlyph.suit), isTrue);
    expect(o.has(KGlyph.beanie), isTrue);
    expect(o.has(KGlyph.mittens), isTrue);
    expect(o.has(KGlyph.footmuff), isTrue);
    expect(o.has(KGlyph.sunhat), isFalse);
    expect(o.stayIn, isFalse);
    expect(_at(_same(-8), 10).stayIn, isTrue);
  });

  test('chaleur : tenue légère, ombrelle et jamais de couverture', () {
    final o = _at(_same(31, sky: Sky.soleil, uv: 7), 9);
    expect(o.has(KGlyph.cardigan), isFalse);
    expect(o.has(KGlyph.parasol), isTrue);
    expect(o.has(KGlyph.water), isTrue);
    expect(o.tips.map((t) => t.text).join(), contains('Ne couvrez pas'));
  });

  test('la pluie de l’après-midi compte dès le matin', () {
    final f = _forecast(
      (at) => WeatherHour(
        at: at,
        temp: 15,
        felt: 15,
        sky: at.hour >= 15 ? Sky.pluie : Sky.soleil,
      ),
    );
    final o = _at(f, 9);
    expect(o.headline, contains('vers 15 h'));
    expect(o.has(KGlyph.rainCover), isTrue);
    expect(o.sky, Sky.pluie);
    // Le ciel, lui, montre le temps de maintenant.
    expect(f.at(_day.add(const Duration(hours: 9)))!.sky, Sky.soleil);
  });

  test('le soir, le conseil prépare le lendemain matin', () {
    final f = _forecast(
      (at) => WeatherHour(
        at: at,
        temp: 12,
        felt: 12,
        sky: at.day == 29 ? Sky.pluie : Sky.nuages,
      ),
    );
    final o = _at(f, 20);
    expect(o.tomorrow, isTrue);
    expect(o.now.at, DateTime(2026, 12, 30, 8));
    expect(o.stroller, isEmpty);
    expect(_at(f, 18).tomorrow, isFalse);
  });

  test('à partir de 3 ans, plus d’accessoires de poussette', () {
    final o = _at(_same(2, sky: Sky.pluie), 10, months: 38);
    expect(o.usesStroller, isFalse);
    expect(o.has(KGlyph.rainCover), isFalse);
    expect(o.has(KGlyph.footmuff), isFalse);
    expect(o.has(KGlyph.boots), isTrue);
  });

  test('brouillard et vent', () {
    final fog = _at(_same(8, sky: Sky.brouillard), 10);
    expect(fog.has(KGlyph.light), isTrue);
    final wind = _at(
      _forecast(
        (at) => WeatherHour(
          at: at,
          temp: 20,
          felt: 20,
          sky: Sky.soleil,
          uv: 5,
          gust: 65,
        ),
      ),
      10,
    );
    // L'ombrelle s'envolerait.
    expect(wind.has(KGlyph.parasol), isFalse);
    expect(wind.tips.map((t) => t.text).join(), contains('capote'));
  });

  test('une prévision trop vieille ne donne rien', () {
    final f = _same(10);
    expect(f.at(_day.add(const Duration(days: 4))), isNull);
    expect(
      outfitFor(f, _day.add(const Duration(days: 4)), ageMonths: 4),
      isNull,
    );
    expect(Forecast.parse(_city, {'error': true}), isNull);
  });

  test('le temps mesuré maintenant passe devant la prévision', () {
    final json = _json()
      ..['current'] = {
        'time': '2026-12-29T12:45',
        'temperature_2m': 11.4,
        'apparent_temperature': 10.2,
        'weather_code': 0,
        'visibility': 24000.0,
        'is_day': 1,
      };
    final f = Forecast.parse(_city, json)!;
    final noon = f.hours.firstWhere((h) => h.at.hour == 12);
    expect(noon.sky, Sky.soleil);
    expect(noon.temp, 11.4);
    expect(f.hours[13].sky, Sky.pluie);
  });

  group('service', () {
    // Midi à Nantes, quel que soit le fuseau de la machine.
    final noon = DateTime.utc(2026, 12, 29, 11);

    test('demande, garde la prévision, et la relit hors connexion', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final asked = <Uri>[];
      final w = WeatherService(
        p,
        () => noon,
        client: MockClient((r) async {
          asked.add(r.url);
          return http.Response(jsonEncode(_json()), 200);
        }),
      );
      await w.refresh();
      expect(asked, isEmpty, reason: 'pas de ville, pas de demande');
      await w.setCity(_city);
      expect(asked.single.host, 'api.open-meteo.com');
      expect(asked.single.queryParameters['latitude'], '47.22');
      expect(w.forecast!.at(noon)!.sky, Sky.pluie);
      expect(w.forecast!.at(noon)!.at.hour, 12);
      await w.refresh();
      expect(asked, hasLength(1), reason: 'moins de 15 minutes');

      final off = WeatherService(
        p,
        () => noon.add(const Duration(hours: 3)),
        client: MockClient((_) async => throw http.ClientException('coupé')),
      );
      expect(off.city!.name, 'Nantes');
      await off.refresh();
      expect(off.forecast!.at(noon)!.felt, 6);
      expect(off.failed, isFalse);
    });

    test('première demande en échec : dit, puis réessaie', () async {
      SharedPreferences.setMockInitialValues({});
      var ok = false;
      final w = WeatherService(
        await SharedPreferences.getInstance(),
        () => noon,
        client: MockClient(
          (_) async => ok
              ? http.Response(jsonEncode(_json()), 200)
              : http.Response('', 500),
        ),
      );
      await w.setCity(_city);
      expect(w.failed, isTrue);
      ok = true;
      await w.refresh();
      expect(w.failed, isFalse);
      expect(w.forecast, isNotNull);
    });

    test('ma position : suivie, arrondie, gardée si elle manque', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      var now = noon;
      (double, double)? here = (47.21837, -1.55362);
      final asked = <String>[];
      WeatherService make() => WeatherService(
        p,
        () => now,
        locate: ({required ask}) async =>
            here ?? (throw const LocateException('refusée')),
        client: MockClient((r) async {
          asked.add(r.url.queryParameters['latitude']!);
          return http.Response(jsonEncode(_json()), 200);
        }),
      );
      var w = make();
      await w.usePosition();
      expect(asked, ['47.22']);
      expect(w.city!.here, isTrue);
      // Le téléphone a voyagé.
      here = (43.3, 5.4);
      now = now.add(const Duration(minutes: 20));
      await w.refresh();
      expect(asked.last, '43.3');
      // Relancée sans autorisation : dernière position connue.
      here = null;
      now = now.add(const Duration(minutes: 20));
      w = make();
      await w.refresh();
      expect(w.city!.here, isTrue);
      expect(asked, ['47.22', '43.3', '43.3']);
      await expectLater(w.usePosition(), throwsA(isA<LocateException>()));
      expect(w.forecast, isNotNull);
    });

    test('recherche de ville', () async {
      SharedPreferences.setMockInitialValues({});
      final w = WeatherService(
        await SharedPreferences.getInstance(),
        () => noon,
        client: MockClient(
          (r) async => http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'results': [
                  {
                    'name': 'Saint-Étienne',
                    'latitude': 45.43,
                    'longitude': 4.39,
                    'admin2': 'Loire',
                    'country': 'France',
                  },
                ],
              }),
            ),
            200,
          ),
        ),
      );
      final l = await w.search('saint-et');
      expect(l.single.name, 'Saint-Étienne');
      expect(l.single.region, 'Loire, France');
      expect(await w.search('s'), isEmpty);
    });
  });

  testWidgets('l’accueil montre la tenue, puis le détail', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    addTearDown(tester.view.reset);
    final clock = morningClock();
    final session = await tester.runAsync(
      () => createDemoSession(clock: clock),
    );
    await tester.pumpWidget(KokoonApp(session: session!));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    for (final sky in Sky.values) {
      session.weather.useSample(demoWeather(sky, clock()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: sky.name);
    }
    session.weather.useSample(demoWeather(Sky.pluie, clock()));
    await tester.pumpAndSettle();
    await showOnHome(tester, find.textContaining('Habillage pluie'));
    await tester.tap(find.textContaining('Habillage pluie').first);
    await tester.pumpAndSettle();
    expect(find.text('Bon à savoir'), findsOneWidget);
    // « Chez moi il y a du soleil » : le ciel et la tenue suivent.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Soleil'));
    await tester.pumpAndSettle();
    expect(session.weather.forecast!.at(clock())!.sky, Sky.soleil);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Soleil'));
    await tester.pumpAndSettle();
    expect(session.weather.forecast!.at(clock())!.sky, Sky.pluie);
    expect(find.textContaining('Open-Meteo'), findsOneWidget);
  });

  testWidgets('la leçon mène au choix de la ville', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    addTearDown(tester.view.reset);
    final demo = await tester.runAsync(
      () => createDemoSession(clock: morningClock()),
    );
    await tester.pumpWidget(KokoonApp(session: demo!));
    await tester.pumpAndSettle();
    final nav = KokoNav.of(tester.element(find.byType(Scaffold).first))!;
    // Animations coupées, la leçon ne suit pas son propre défilement : la
    // relancer une fois la carte en place.
    for (final start in [true, false, true]) {
      nav.lesson.value = start
          ? lessons.firstWhere((l) => l.id == 'meteo')
          : null;
      await tester.pumpAndSettle();
    }
    expect(find.text('Touchez la météo'), findsOneWidget);
    await tester.tap(find.textContaining('Pour sortir avec').first);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Choisissez le lieu'), findsOneWidget);
  });

  testWidgets('première fois : choisir sa ville affiche la tenue', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    addTearDown(tester.view.reset);
    final now = DateTime.utc(2026, 12, 29, 10);
    final session = (await tester.runAsync(
      () => createDemoSession(clock: () => now),
    ))!;
    session.weather = WeatherService(
      session.drafts.prefs,
      () => now,
      client: MockClient(
        (r) async => http.Response(
          jsonEncode(
            r.url.host.startsWith('geocoding')
                ? {
                    'results': [
                      {'name': 'Nantes', 'latitude': 47.2, 'longitude': -1.5},
                    ],
                  }
                : _json(),
          ),
          200,
        ),
      ),
    );
    await tester.pumpWidget(KokoonApp(session: session));
    await tester.pumpAndSettle();
    await showOnHome(tester, find.text('Quel temps pour sortir ?'));
    await tester.tap(find.text('Quel temps pour sortir ?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Nant');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nantes').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Pour sortir avec'), findsOneWidget);
    expect(find.textContaining('Habillage pluie'), findsWidgets);
  });
}
