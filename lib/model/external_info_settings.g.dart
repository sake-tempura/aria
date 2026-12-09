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
  enableEarthquakeWarning: json['enableEarthquakeWarning'] as bool? ?? false,
  earthquakeWarningIntensity:
      json['earthquakeWarningIntensity'] as String? ??
      defaultEarthquakeWarningIntensity,
  enableEarthquakeWarningTts:
      json['enableEarthquakeWarningTts'] as bool? ?? false,
  earthquakeWarningTtsVoice: json['earthquakeWarningTtsVoice'] as String?,
  earthquakeWarningToastDurationMs:
      (json['earthquakeWarningToastDurationMs'] as num?)?.toInt() ??
      defaultEarthquakeWarningToastDurationMs,
  earthquakeWarningTtsRate:
      (json['earthquakeWarningTtsRate'] as num?)?.toDouble() ??
      defaultEarthquakeWarningTtsRate,
  earthquakeWarningNotificationStyle:
      json['earthquakeWarningNotificationStyle'] as String? ??
      defaultEarthquakeWarningNotificationStyle,
  earthquakeWarningRegionFilter:
      (json['earthquakeWarningRegionFilter'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  enableEarthquakeWarningRegionFilter:
      json['enableEarthquakeWarningRegionFilter'] as bool? ?? false,
  earthquakeWarningThrottleTimeSec:
      (json['earthquakeWarningThrottleTimeSec'] as num?)?.toInt() ??
      defaultEarthquakeWarningThrottleTimeSec,
  earthquakeWarningIgnoreTraining:
      json['earthquakeWarningIgnoreTraining'] as bool? ?? true,
  earthquakeWarningConnectionNotify:
      json['earthquakeWarningConnectionNotify'] as bool? ?? true,
  earthquakeWarningLogLevel:
      json['earthquakeWarningLogLevel'] as String? ??
      defaultEarthquakeWarningLogLevel,
  earthquakeWarningReportNumber: (json['earthquakeWarningReportNumber'] as num?)
      ?.toInt(),
  earthquakeWarningFinalOnly:
      json['earthquakeWarningFinalOnly'] as bool? ?? false,
  earthquakeWarningReportFilterMode:
      json['earthquakeWarningReportFilterMode'] as String? ??
      defaultEarthquakeWarningReportFilterMode,
  enableTsunamiWarning: json['enableTsunamiWarning'] as bool? ?? true,
  enableTsunamiForecastNotification:
      json['enableTsunamiForecastNotification'] as bool? ?? false,
  enableEarthquakeInfoNotification:
      json['enableEarthquakeInfoNotification'] as bool? ?? false,
  enableSpecialEqNotification:
      json['enableSpecialEqNotification'] as bool? ?? true,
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
  'enableEarthquakeWarning': instance.enableEarthquakeWarning,
  'earthquakeWarningIntensity': instance.earthquakeWarningIntensity,
  'enableEarthquakeWarningTts': instance.enableEarthquakeWarningTts,
  'earthquakeWarningTtsVoice': ?instance.earthquakeWarningTtsVoice,
  'earthquakeWarningToastDurationMs': instance.earthquakeWarningToastDurationMs,
  'earthquakeWarningTtsRate': instance.earthquakeWarningTtsRate,
  'earthquakeWarningNotificationStyle':
      instance.earthquakeWarningNotificationStyle,
  'earthquakeWarningRegionFilter': instance.earthquakeWarningRegionFilter,
  'enableEarthquakeWarningRegionFilter':
      instance.enableEarthquakeWarningRegionFilter,
  'earthquakeWarningThrottleTimeSec': instance.earthquakeWarningThrottleTimeSec,
  'earthquakeWarningIgnoreTraining': instance.earthquakeWarningIgnoreTraining,
  'earthquakeWarningConnectionNotify':
      instance.earthquakeWarningConnectionNotify,
  'earthquakeWarningLogLevel': instance.earthquakeWarningLogLevel,
  'earthquakeWarningReportNumber': ?instance.earthquakeWarningReportNumber,
  'earthquakeWarningFinalOnly': instance.earthquakeWarningFinalOnly,
  'earthquakeWarningReportFilterMode':
      instance.earthquakeWarningReportFilterMode,
  'enableTsunamiWarning': instance.enableTsunamiWarning,
  'enableTsunamiForecastNotification':
      instance.enableTsunamiForecastNotification,
  'enableEarthquakeInfoNotification': instance.enableEarthquakeInfoNotification,
  'enableSpecialEqNotification': instance.enableSpecialEqNotification,
};
