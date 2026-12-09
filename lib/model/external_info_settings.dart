import 'package:freezed_annotation/freezed_annotation.dart';

part 'external_info_settings.freezed.dart';
part 'external_info_settings.g.dart';

const defaultWeatherLatitude = 35.6895;
const defaultWeatherLongitude = 139.6917;
const defaultWeatherLocationName = 'Tokyo, JP';
const defaultWeatherGeocodingLanguage = 'ja';
const defaultWeatherSearchResultLimit = 10;
const defaultWeatherModel = 'jma_seamless';
const defaultWeatherForecastDays = 3;
const maxWeatherForecastDays = 3;
const defaultWeatherRefreshIntervalSec = 3600;
const defaultWeatherFooterFormat =
    '{locationName} | {timezoneAbbreviation} | {updateTime}';
const defaultEarthquakeApiUrl = 'https://api.wolfx.jp/jma_eqlist.json';
const defaultEarthquakeRefreshIntervalSec = 60;
const defaultEarthquakeHistoryCount = 4;
const defaultEarthquakeWarningIntensity = '3';
const defaultEarthquakeWarningToastDurationMs = 10000;
const defaultEarthquakeWarningTtsRate = 1.0;
const defaultEarthquakeWarningNotificationStyle = 'standard';
const defaultEarthquakeWarningThrottleTimeSec = 60;
const defaultEarthquakeWarningLogLevel = 'basic';
const defaultEarthquakeWarningReportFilterMode = 'any';

@freezed
@JsonSerializable()
class const ExternalInfoSettings({
  final double weatherLatitude = defaultWeatherLatitude,
  final double weatherLongitude = defaultWeatherLongitude,
  final String weatherLocationName = defaultWeatherLocationName,
  final String weatherGeocodingLanguage = defaultWeatherGeocodingLanguage,
  final int weatherSearchResultLimit = defaultWeatherSearchResultLimit,
  final String weatherModel = defaultWeatherModel,
  final int weatherForecastDays = defaultWeatherForecastDays,
  final int weatherRefreshIntervalSec = defaultWeatherRefreshIntervalSec,
  final bool weatherShowFooterInfo = true,
  final String weatherFooterFormat = defaultWeatherFooterFormat,
  final String earthquakeApiUrl = defaultEarthquakeApiUrl,
  final int earthquakeRefreshIntervalSec = defaultEarthquakeRefreshIntervalSec,
  final int earthquakeHistoryCount = defaultEarthquakeHistoryCount,
  final bool enableEarthquakeWarning = false,
  final String earthquakeWarningIntensity = defaultEarthquakeWarningIntensity,
  final bool enableEarthquakeWarningTts = false,
  final String? earthquakeWarningTtsVoice,
  final int earthquakeWarningToastDurationMs =
      defaultEarthquakeWarningToastDurationMs,
  final double earthquakeWarningTtsRate = defaultEarthquakeWarningTtsRate,
  final String earthquakeWarningNotificationStyle =
      defaultEarthquakeWarningNotificationStyle,
  final List<String> earthquakeWarningRegionFilter = const [],
  final bool enableEarthquakeWarningRegionFilter = false,
  final int earthquakeWarningThrottleTimeSec =
      defaultEarthquakeWarningThrottleTimeSec,
  final bool earthquakeWarningIgnoreTraining = true,
  final bool earthquakeWarningConnectionNotify = true,
  final String earthquakeWarningLogLevel = defaultEarthquakeWarningLogLevel,
  final int? earthquakeWarningReportNumber,
  final bool earthquakeWarningFinalOnly = false,
  final String earthquakeWarningReportFilterMode =
      defaultEarthquakeWarningReportFilterMode,
  final bool enableTsunamiWarning = true,
  final bool enableTsunamiForecastNotification = false,
  final bool enableEarthquakeInfoNotification = false,
  final bool enableSpecialEqNotification = true,
}) with _$ExternalInfoSettings {
  factory fromJson(Map<String, Object?> json) =>
      _$ExternalInfoSettingsFromJson(json);

  Map<String, Object?> toJson() => _$ExternalInfoSettingsToJson(this);
}
