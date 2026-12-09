// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'external_info_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ExternalInfoSettings _$ExternalInfoSettingsFromJson(
  Map<String, dynamic> json,
) => ExternalInfoSettings(
  weatherLatitude:
      (json['weatherLatitude'] as num?)?.toDouble() ?? defaultWeatherLatitude,
  weatherLongitude:
      (json['weatherLongitude'] as num?)?.toDouble() ?? defaultWeatherLongitude,
  weatherLocationName:
      json['weatherLocationName'] as String? ?? defaultWeatherLocationName,
  weatherGeocodingLanguage:
      json['weatherGeocodingLanguage'] as String? ??
      defaultWeatherGeocodingLanguage,
  weatherSearchResultLimit:
      (json['weatherSearchResultLimit'] as num?)?.toInt() ??
      defaultWeatherSearchResultLimit,
  weatherModel: json['weatherModel'] as String? ?? defaultWeatherModel,
  weatherForecastDays:
      (json['weatherForecastDays'] as num?)?.toInt() ??
      defaultWeatherForecastDays,
  weatherRefreshIntervalSec:
      (json['weatherRefreshIntervalSec'] as num?)?.toInt() ??
      defaultWeatherRefreshIntervalSec,
  weatherShowFooterInfo: json['weatherShowFooterInfo'] as bool? ?? true,
  weatherFooterFormat:
      json['weatherFooterFormat'] as String? ?? defaultWeatherFooterFormat,
  earthquakeApiUrl:
      json['earthquakeApiUrl'] as String? ?? defaultEarthquakeApiUrl,
  earthquakeRefreshIntervalSec:
      (json['earthquakeRefreshIntervalSec'] as num?)?.toInt() ??
      defaultEarthquakeRefreshIntervalSec,
  earthquakeHistoryCount:
      (json['earthquakeHistoryCount'] as num?)?.toInt() ??
      defaultEarthquakeHistoryCount,
);

Map<String, dynamic> _$ExternalInfoSettingsToJson(
  ExternalInfoSettings instance,
) => <String, dynamic>{
  'weatherLatitude': instance.weatherLatitude,
  'weatherLongitude': instance.weatherLongitude,
  'weatherLocationName': instance.weatherLocationName,
  'weatherGeocodingLanguage': instance.weatherGeocodingLanguage,
  'weatherSearchResultLimit': instance.weatherSearchResultLimit,
  'weatherModel': instance.weatherModel,
  'weatherForecastDays': instance.weatherForecastDays,
  'weatherRefreshIntervalSec': instance.weatherRefreshIntervalSec,
  'weatherShowFooterInfo': instance.weatherShowFooterInfo,
  'weatherFooterFormat': instance.weatherFooterFormat,
  'earthquakeApiUrl': instance.earthquakeApiUrl,
  'earthquakeRefreshIntervalSec': instance.earthquakeRefreshIntervalSec,
  'earthquakeHistoryCount': instance.earthquakeHistoryCount,
};
