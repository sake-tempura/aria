import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/external_info_settings.dart';
import '../util/earthquake.dart';
import '../util/open_meteo.dart';
import 'dio_provider.dart';
import 'external_info_settings_notifier_provider.dart';

part 'external_info_provider.g.dart';

Map<String, Object?> _decodeJsonObject(Response<dynamic> response) {
  final data = response.data;
  if (data is Map<String, Object?>) return data;
  if (data is Map) return data.cast<String, Object?>();
  if (data is String) {
    final decoded = jsonDecode(data);
    if (decoded is Map) return decoded.cast<String, Object?>();
  }
  throw const FormatException('Expected a JSON object');
}

@riverpod
Future<OpenMeteoWeatherResult> openMeteoWeather(Ref ref) async {
  final settings = ref.watch(externalInfoSettingsNotifierProvider);
  final response = await ref
      .watch(dioProvider)
      .getUri<dynamic>(buildOpenMeteoForecastUri(settings));
  return OpenMeteoWeatherResult(
    weather: parseOpenMeteoWeather(_decodeJsonObject(response)),
    fetchedAt: DateTime.now(),
  );
}

Future<List<OpenMeteoLocation>> searchOpenMeteoLocations(
  Dio dio,
  ExternalInfoSettings settings,
  String query,
) async {
  final response = await dio.getUri<dynamic>(
    buildOpenMeteoGeocodingUri(query, settings),
  );
  return parseOpenMeteoLocations(_decodeJsonObject(response));
}

@riverpod
Future<List<EarthquakeListEntry>> earthquakeHistory(Ref ref) async {
  final settings = ref.watch(externalInfoSettingsNotifierProvider);
  final baseUri = Uri.parse(settings.earthquakeApiUrl);
  final uri = baseUri.replace(
    queryParameters: {
      ...baseUri.queryParameters,
      '_': DateTime.now().millisecondsSinceEpoch.toString(),
    },
  );
  final response = await ref
      .watch(dioProvider)
      .getUri<dynamic>(
        uri,
        options: Options(
          responseType: ResponseType.json,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
  final entries = extractEarthquakeListEntries(_decodeJsonObject(response));
  if (entries.isEmpty) {
    throw const FormatException('Earthquake list payload has no valid entries');
  }
  return entries.take(settings.earthquakeHistoryCount.clamp(0, 50)).toList();
}
