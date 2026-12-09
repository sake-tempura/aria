// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'external_info_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(openMeteoWeather)
final openMeteoWeatherProvider = OpenMeteoWeatherProvider._();

final class OpenMeteoWeatherProvider
    extends
        $FunctionalProvider<
          AsyncValue<OpenMeteoWeatherResult>,
          OpenMeteoWeatherResult,
          FutureOr<OpenMeteoWeatherResult>
        >
    with
        $FutureModifier<OpenMeteoWeatherResult>,
        $FutureProvider<OpenMeteoWeatherResult> {
  OpenMeteoWeatherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'openMeteoWeatherProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$openMeteoWeatherHash();

  @$internal
  @override
  $FutureProviderElement<OpenMeteoWeatherResult> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OpenMeteoWeatherResult> create(Ref ref) {
    return openMeteoWeather(ref);
  }
}

String _$openMeteoWeatherHash() => r'd68638f57356f10f1121827068b7391b3bfc71a3';

@ProviderFor(earthquakeHistory)
final earthquakeHistoryProvider = EarthquakeHistoryProvider._();

final class EarthquakeHistoryProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<EarthquakeListEntry>>,
          List<EarthquakeListEntry>,
          FutureOr<List<EarthquakeListEntry>>
        >
    with
        $FutureModifier<List<EarthquakeListEntry>>,
        $FutureProvider<List<EarthquakeListEntry>> {
  EarthquakeHistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'earthquakeHistoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$earthquakeHistoryHash();

  @$internal
  @override
  $FutureProviderElement<List<EarthquakeListEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<EarthquakeListEntry>> create(Ref ref) {
    return earthquakeHistory(ref);
  }
}

String _$earthquakeHistoryHash() => r'85c958494729adf29dfd8f95b79e9fe4ba050c79';
