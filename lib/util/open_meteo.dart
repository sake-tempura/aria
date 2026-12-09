import '../model/external_info_settings.dart';

const openMeteoApiHost = 'api.open-meteo.com';
const openMeteoGeocodingApiHost = 'geocoding-api.open-meteo.com';
const weatherIconBaseUrl = 'https://cdn.meteocons.com/3.0.0-next.10/svg/fill';
const openMeteoAttributionUrl = 'https://open-meteo.com/';

class const OpenMeteoForecastDay({
  required final String date,
  required final int weatherCode,
  required final double? temperatureMax,
  required final double? temperatureMin,
});

class const OpenMeteoWeatherResponse({
  required final double latitude,
  required final double longitude,
  required final String timezone,
  required final String timezoneAbbreviation,
  required final List<OpenMeteoForecastDay> daily,
});

class const OpenMeteoWeatherResult({
  required final OpenMeteoWeatherResponse weather,
  required final DateTime fetchedAt,
});

class const OpenMeteoLocation({
  required final String name,
  required final double latitude,
  required final double longitude,
  final String? timezone,
  final String? admin1,
  final String? admin2,
  final String? country,
  final String? countryCode,
});

int clampWeatherForecastDays(int value) {
  return value.clamp(1, maxWeatherForecastDays);
}

Uri buildOpenMeteoForecastUri(ExternalInfoSettings settings) {
  return Uri.https(openMeteoApiHost, '/v1/forecast', {
    'latitude': settings.weatherLatitude.toString(),
    'longitude': settings.weatherLongitude.toString(),
    'timezone': 'auto',
    'daily': 'weathercode,temperature_2m_max,temperature_2m_min',
    'forecast_days': clampWeatherForecastDays(settings.weatherForecastDays)
        .toString(),
    if (settings.weatherModel.trim().isNotEmpty)
      'models': settings.weatherModel.trim(),
  });
}

Uri buildOpenMeteoGeocodingUri(String query, ExternalInfoSettings settings) {
  return Uri.https(openMeteoGeocodingApiHost, '/v1/search', {
    'name': query,
    'language': settings.weatherGeocodingLanguage.trim().isEmpty
        ? defaultWeatherGeocodingLanguage
        : settings.weatherGeocodingLanguage.trim(),
    'count': settings.weatherSearchResultLimit.clamp(1, 50).toString(),
  });
}

double? _asDouble(Object? value) {
  return switch (value) {
    num() => value.toDouble(),
    String() => double.tryParse(value),
    _ => null,
  };
}

int? _asInt(Object? value) {
  return switch (value) {
    int() => value,
    num() => value.toInt(),
    String() => int.tryParse(value),
    _ => null,
  };
}

OpenMeteoWeatherResponse parseOpenMeteoWeather(Map<String, Object?> json) {
  final dailyJson = json['daily'];
  if (dailyJson is! Map) {
    throw const FormatException('Missing daily forecast');
  }
  final times = dailyJson['time'];
  final weatherCodes = dailyJson['weathercode'];
  final maxTemperatures = dailyJson['temperature_2m_max'];
  final minTemperatures = dailyJson['temperature_2m_min'];
  if (times is! List || weatherCodes is! List) {
    throw const FormatException('Invalid daily forecast');
  }
  final daily = <OpenMeteoForecastDay>[];
  for (var index = 0; index < times.length; index++) {
    final date = times[index];
    final weatherCode = index < weatherCodes.length
        ? _asInt(weatherCodes[index])
        : null;
    if (date is! String || weatherCode == null) continue;
    daily.add(
      OpenMeteoForecastDay(
        date: date,
        weatherCode: weatherCode,
        temperatureMax:
            maxTemperatures is List && index < maxTemperatures.length
            ? _asDouble(maxTemperatures[index])
            : null,
        temperatureMin:
            minTemperatures is List && index < minTemperatures.length
            ? _asDouble(minTemperatures[index])
            : null,
      ),
    );
  }
  if (daily.isEmpty) {
    throw const FormatException('Empty daily forecast');
  }
  return OpenMeteoWeatherResponse(
    latitude: _asDouble(json['latitude']) ?? 0.0,
    longitude: _asDouble(json['longitude']) ?? 0.0,
    timezone: json['timezone'] as String? ?? '',
    timezoneAbbreviation: json['timezone_abbreviation'] as String? ?? '',
    daily: daily,
  );
}

List<OpenMeteoLocation> parseOpenMeteoLocations(Map<String, Object?> json) {
  final results = json['results'];
  if (results is! List) return const [];
  final locations = <OpenMeteoLocation>[];
  for (final result in results) {
    if (result is! Map) continue;
    final map = result.cast<String, Object?>();
    final location = OpenMeteoLocation(
      name: map['name'] as String? ?? '',
      latitude: _asDouble(map['latitude']) ?? 0.0,
      longitude: _asDouble(map['longitude']) ?? 0.0,
      timezone: map['timezone'] as String?,
      admin1: map['admin1'] as String?,
      admin2: map['admin2'] as String?,
      country: map['country'] as String?,
      countryCode: map['country_code'] as String?,
    );
    if (location.name.isNotEmpty) locations.add(location);
  }
  return locations;
}

String buildOpenMeteoLocationLabel(OpenMeteoLocation location) {
  return [
    location.name,
    if (location.admin1 case final admin1? when admin1 != location.name) admin1,
    if (location.country case final country? when country.isNotEmpty) country,
  ].join(', ');
}

String weatherIconName(int weatherCode) {
  return switch (weatherCode) {
    0 => 'clear-day',
    1 || 2 => 'partly-cloudy-day',
    3 => 'overcast',
    45 || 48 => 'fog',
    51 || 53 || 55 => 'drizzle',
    56 || 57 => 'sleet',
    61 || 63 || 65 => 'rain',
    66 || 67 => 'sleet',
    71 || 73 || 75 || 77 => 'snow',
    80 || 81 || 82 => 'rain',
    85 || 86 => 'snow',
    95 || 96 || 99 => 'thunderstorms',
    _ => 'overcast',
  };
}

String weatherIconUrl(int weatherCode) {
  return '$weatherIconBaseUrl/${weatherIconName(weatherCode)}.svg';
}

final _svgAnimationElementPattern = RegExp(
  r'<(animate|animateTransform|animateMotion|set)\b[^>]*(?:/>|>[\s\S]*?</\1>)',
);

String normalizeMeteoconsSvg(String svg) {
  return svg
      .replaceAll(_svgAnimationElementPattern, '')
      .replaceAll('stroke="#e6effc"', 'stroke="#94a3b8"');
}

DateTime? parseWeatherDate(String value) {
  final parts = value.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime.utc(year, month, day);
}

String formatWeatherFooter({
  required String format,
  required String locationName,
  required double latitude,
  required double longitude,
  required OpenMeteoWeatherResponse weather,
  required String updateTime,
  required String source,
}) {
  final replacements = {
    '{location}': locationName,
    '{locationName}': locationName,
    '{latitude}': latitude.toStringAsFixed(2),
    '{longitude}': longitude.toStringAsFixed(2),
    '{timezone}': weather.timezone,
    '{timezoneAbbreviation}': weather.timezoneAbbreviation,
    '{updateTime}': updateTime,
    '{source}': source,
  };
  return format.replaceAllMapped(
    RegExp(r'\{[^}]+\}'),
    (match) => replacements[match.group(0)] ?? match.group(0)!,
  );
}
