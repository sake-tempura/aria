// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'external_info_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ExternalInfoSettings {


/// Create a copy of ExternalInfoSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExternalInfoSettingsCopyWith<ExternalInfoSettings> get copyWith => _$ExternalInfoSettingsCopyWithImpl<ExternalInfoSettings>(this as ExternalInfoSettings, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ExternalInfoSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExternalInfoSettings&&(identical(other.weatherLatitude, _this.weatherLatitude) || other.weatherLatitude == _this.weatherLatitude)&&(identical(other.weatherLongitude, _this.weatherLongitude) || other.weatherLongitude == _this.weatherLongitude)&&(identical(other.weatherLocationName, _this.weatherLocationName) || other.weatherLocationName == _this.weatherLocationName)&&(identical(other.weatherGeocodingLanguage, _this.weatherGeocodingLanguage) || other.weatherGeocodingLanguage == _this.weatherGeocodingLanguage)&&(identical(other.weatherSearchResultLimit, _this.weatherSearchResultLimit) || other.weatherSearchResultLimit == _this.weatherSearchResultLimit)&&(identical(other.weatherModel, _this.weatherModel) || other.weatherModel == _this.weatherModel)&&(identical(other.weatherForecastDays, _this.weatherForecastDays) || other.weatherForecastDays == _this.weatherForecastDays)&&(identical(other.weatherRefreshIntervalSec, _this.weatherRefreshIntervalSec) || other.weatherRefreshIntervalSec == _this.weatherRefreshIntervalSec)&&(identical(other.weatherShowFooterInfo, _this.weatherShowFooterInfo) || other.weatherShowFooterInfo == _this.weatherShowFooterInfo)&&(identical(other.weatherFooterFormat, _this.weatherFooterFormat) || other.weatherFooterFormat == _this.weatherFooterFormat)&&(identical(other.earthquakeApiUrl, _this.earthquakeApiUrl) || other.earthquakeApiUrl == _this.earthquakeApiUrl)&&(identical(other.earthquakeRefreshIntervalSec, _this.earthquakeRefreshIntervalSec) || other.earthquakeRefreshIntervalSec == _this.earthquakeRefreshIntervalSec)&&(identical(other.earthquakeHistoryCount, _this.earthquakeHistoryCount) || other.earthquakeHistoryCount == _this.earthquakeHistoryCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExternalInfoSettings;
  return Object.hash(runtimeType,_this.weatherLatitude,_this.weatherLongitude,_this.weatherLocationName,_this.weatherGeocodingLanguage,_this.weatherSearchResultLimit,_this.weatherModel,_this.weatherForecastDays,_this.weatherRefreshIntervalSec,_this.weatherShowFooterInfo,_this.weatherFooterFormat,_this.earthquakeApiUrl,_this.earthquakeRefreshIntervalSec,_this.earthquakeHistoryCount);
}

@override
String toString() {
  final _this = this as ExternalInfoSettings;
  return 'ExternalInfoSettings(weatherLatitude: ${_this.weatherLatitude}, weatherLongitude: ${_this.weatherLongitude}, weatherLocationName: ${_this.weatherLocationName}, weatherGeocodingLanguage: ${_this.weatherGeocodingLanguage}, weatherSearchResultLimit: ${_this.weatherSearchResultLimit}, weatherModel: ${_this.weatherModel}, weatherForecastDays: ${_this.weatherForecastDays}, weatherRefreshIntervalSec: ${_this.weatherRefreshIntervalSec}, weatherShowFooterInfo: ${_this.weatherShowFooterInfo}, weatherFooterFormat: ${_this.weatherFooterFormat}, earthquakeApiUrl: ${_this.earthquakeApiUrl}, earthquakeRefreshIntervalSec: ${_this.earthquakeRefreshIntervalSec}, earthquakeHistoryCount: ${_this.earthquakeHistoryCount})';
}


}

/// @nodoc
abstract mixin class $ExternalInfoSettingsCopyWith<$Res>  {
  factory $ExternalInfoSettingsCopyWith(ExternalInfoSettings value, $Res Function(ExternalInfoSettings) _then) = _$ExternalInfoSettingsCopyWithImpl;
@useResult
$Res call({
 double weatherLatitude, double weatherLongitude, String weatherLocationName, String weatherGeocodingLanguage, int weatherSearchResultLimit, String weatherModel, int weatherForecastDays, int weatherRefreshIntervalSec, bool weatherShowFooterInfo, String weatherFooterFormat, String earthquakeApiUrl, int earthquakeRefreshIntervalSec, int earthquakeHistoryCount
});




}
/// @nodoc
class _$ExternalInfoSettingsCopyWithImpl<$Res>
    implements $ExternalInfoSettingsCopyWith<$Res> {
  _$ExternalInfoSettingsCopyWithImpl(this._self, this._then);

  final ExternalInfoSettings _self;
  final $Res Function(ExternalInfoSettings) _then;

/// Create a copy of ExternalInfoSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? weatherLatitude = null,Object? weatherLongitude = null,Object? weatherLocationName = null,Object? weatherGeocodingLanguage = null,Object? weatherSearchResultLimit = null,Object? weatherModel = null,Object? weatherForecastDays = null,Object? weatherRefreshIntervalSec = null,Object? weatherShowFooterInfo = null,Object? weatherFooterFormat = null,Object? earthquakeApiUrl = null,Object? earthquakeRefreshIntervalSec = null,Object? earthquakeHistoryCount = null,}) {
  return _then(ExternalInfoSettings(
weatherLatitude: null == weatherLatitude ? _self.weatherLatitude : weatherLatitude // ignore: cast_nullable_to_non_nullable
as double,weatherLongitude: null == weatherLongitude ? _self.weatherLongitude : weatherLongitude // ignore: cast_nullable_to_non_nullable
as double,weatherLocationName: null == weatherLocationName ? _self.weatherLocationName : weatherLocationName // ignore: cast_nullable_to_non_nullable
as String,weatherGeocodingLanguage: null == weatherGeocodingLanguage ? _self.weatherGeocodingLanguage : weatherGeocodingLanguage // ignore: cast_nullable_to_non_nullable
as String,weatherSearchResultLimit: null == weatherSearchResultLimit ? _self.weatherSearchResultLimit : weatherSearchResultLimit // ignore: cast_nullable_to_non_nullable
as int,weatherModel: null == weatherModel ? _self.weatherModel : weatherModel // ignore: cast_nullable_to_non_nullable
as String,weatherForecastDays: null == weatherForecastDays ? _self.weatherForecastDays : weatherForecastDays // ignore: cast_nullable_to_non_nullable
as int,weatherRefreshIntervalSec: null == weatherRefreshIntervalSec ? _self.weatherRefreshIntervalSec : weatherRefreshIntervalSec // ignore: cast_nullable_to_non_nullable
as int,weatherShowFooterInfo: null == weatherShowFooterInfo ? _self.weatherShowFooterInfo : weatherShowFooterInfo // ignore: cast_nullable_to_non_nullable
as bool,weatherFooterFormat: null == weatherFooterFormat ? _self.weatherFooterFormat : weatherFooterFormat // ignore: cast_nullable_to_non_nullable
as String,earthquakeApiUrl: null == earthquakeApiUrl ? _self.earthquakeApiUrl : earthquakeApiUrl // ignore: cast_nullable_to_non_nullable
as String,earthquakeRefreshIntervalSec: null == earthquakeRefreshIntervalSec ? _self.earthquakeRefreshIntervalSec : earthquakeRefreshIntervalSec // ignore: cast_nullable_to_non_nullable
as int,earthquakeHistoryCount: null == earthquakeHistoryCount ? _self.earthquakeHistoryCount : earthquakeHistoryCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



// dart format on
