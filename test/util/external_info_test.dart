import 'package:aria/model/aria_backup.dart';
import 'package:aria/model/external_info_settings.dart';
import 'package:aria/util/earthquake.dart';
import 'package:aria/util/open_meteo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('open_meteo', () {
    test('builds forecast uri with Tempura-compatible parameters', () {
      const settings = ExternalInfoSettings(
        weatherLatitude: 35.1,
        weatherLongitude: 139.2,
        weatherForecastDays: 99,
      );
      final uri = buildOpenMeteoForecastUri(settings);
      expect(uri.host, openMeteoApiHost);
      expect(uri.queryParameters['latitude'], '35.1');
      expect(uri.queryParameters['longitude'], '139.2');
      expect(uri.queryParameters['timezone'], 'auto');
      expect(
        uri.queryParameters['daily'],
        'weathercode,temperature_2m_max,temperature_2m_min',
      );
      expect(uri.queryParameters['forecast_days'], '3');
      expect(uri.queryParameters['models'], 'jma_seamless');
    });

    test('parses daily weather response', () {
      final weather = parseOpenMeteoWeather({
        'latitude': 35.1,
        'longitude': 139.2,
        'timezone': 'Asia/Tokyo',
        'timezone_abbreviation': 'JST',
        'daily': {
          'time': ['2026-01-02', '2026-01-03'],
          'weathercode': [0, 61],
          'temperature_2m_max': [12.4, 9.8],
          'temperature_2m_min': [3.2, 1.0],
        },
      });
      expect(weather.timezone, 'Asia/Tokyo');
      expect(weather.daily, hasLength(2));
      expect(weather.daily[0].weatherCode, 0);
      expect(weather.daily[1].temperatureMin, 1.0);
    });

    test('formats footer placeholders and leaves unknown placeholders', () {
      const weather = OpenMeteoWeatherResponse(
        latitude: 35.1,
        longitude: 139.2,
        timezone: 'Asia/Tokyo',
        timezoneAbbreviation: 'JST',
        daily: [],
      );
      expect(
        formatWeatherFooter(
          format: '{locationName}|{timezoneAbbreviation}|{unknown}',
          locationName: 'Tokyo, JP',
          latitude: 35.1,
          longitude: 139.2,
          weather: weather,
          updateTime: 'now',
          source: 'Open-Meteo.com',
        ),
        'Tokyo, JP|JST|{unknown}',
      );
    });

    test('normalizes meteocons svg for flutter rendering', () {
      const input =
          '<svg><g><animateTransform attributeName="transform" type="rotate"/>' +
          '<animate attributeName="opacity"></animate>' +
          '<path stroke="#e6effc" fill="#f3f7fe"/></g></svg>';

      final normalized = normalizeMeteoconsSvg(input);

      expect(normalized.contains('<animate'), isFalse);
      expect(normalized.contains('stroke="#94a3b8"'), isTrue);
      expect(normalized.contains('fill="#f3f7fe"'), isTrue);
    });

    test('parses and labels geocoding results', () {
      final locations = parseOpenMeteoLocations({
        'results': [
          {
            'name': 'Tokyo',
            'latitude': 35.6895,
            'longitude': 139.6917,
            'admin1': 'Tokyo',
            'country': 'Japan',
          },
        ],
      });
      expect(locations, hasLength(1));
      expect(buildOpenMeteoLocationLabel(locations.single), 'Tokyo, Japan');
    });
  });

  group('external info settings', () {
    test('survive backup round-trip', () {
      const settings = ExternalInfoSettings(
        weatherLatitude: 34.0,
        weatherLongitude: 135.0,
        weatherLocationName: 'Osaka, JP',
        earthquakeHistoryCount: 8,
        enableEarthquakeWarning: true,
        earthquakeWarningIntensity: '5-',
        earthquakeWarningRegionFilter: ['kanto'],
        earthquakeWarningReportFilterMode: 'both',
        earthquakeWarningReportNumber: 2,
        enableTsunamiWarning: false,
        enableTsunamiForecastNotification: true,
        enableEarthquakeInfoNotification: true,
        enableSpecialEqNotification: false,
      );
      const backup = AriaBackup(externalInfoSettings: settings);
      final restored = AriaBackup.fromJson(backup.toJson());
      expect(restored.externalInfoSettings, settings);
    });
  });

  group('earthquake', () {
    test(
      'extracts numbered entries in numeric order with legacy normalization',
      () {
        final entries = extractEarthquakeListEntries({
          'No10': {
            'location': '十番目',
            'time': '2026/01/02 03:04',
            'shindo': 3,
            'magnitude': 4.5,
            'depth': 10,
          },
          'No2': {
            'Title': '地震情報',
            'EventID': 'event-2',
            'time': '2026/01/02 01:02',
            'time_full': '2026/01/02 01:02:03',
            'location': '二番目',
            'magnitude': '5.1',
            'shindo': '5弱',
            'depth': '20km',
            'latitude': '35.0',
            'longitude': '139.0',
            'info': 'info',
          },
        });
        expect(entries, hasLength(2));
        expect(entries[0].eventId, 'event-2');
        expect(entries[1].eventId, 'legacy:2026/01/02 03:04:十番目');
        expect(entries[1].magnitude, '4.5');
      },
    );

    test('normalizes and formats intensity', () {
      expect(normalizeEarthquakeIntensity('震度 5弱'), '5-');
      expect(formatEarthquakeIntensity('5+'), '5強');
      expect(earthquakeIntensityColorValue('7'), (0xff5d0090, 0xffffffff));
    });

    test('parses timezone-less datetime as JST', () {
      final date = parseJstDateTime('2026/01/02 03:04:05');
      expect(date.toUtc().toIso8601String(), '2026-01-01T18:04:05.000Z');
      final jstClock = toJstClock(date);
      expect(jstClock.year, 2026);
      expect(jstClock.month, 1);
      expect(jstClock.day, 2);
      expect(jstClock.hour, 3);
    });

    test('keeps zoned datetime unchanged', () {
      final date = parseJstDateTime('2026-01-02T03:04:05Z');
      expect(date.toUtc().toIso8601String(), '2026-01-02T03:04:05.000Z');
    });

    test('formats magnitude only when numeric', () {
      expect(formatEarthquakeMagnitude('4.5'), 'M 4.5');
      expect(formatEarthquakeMagnitude('unknown'), '-');
    });
  });
}
