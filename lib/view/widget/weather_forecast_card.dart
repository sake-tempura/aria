import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../provider/dio_provider.dart';
import '../../provider/external_info_provider.dart';
import '../../provider/external_info_settings_notifier_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/launch_url.dart';
import '../../util/open_meteo.dart';
import '../dialog/message_dialog.dart';
import '../dialog/radio_dialog.dart';
import '../dialog/text_field_dialog.dart';

class const WeatherForecastCard({super.key}) extends HookConsumerWidget {
  String _summary(int weatherCode) {
    return switch (weatherCode) {
      0 => t.aria.weatherClearSky,
      1 => t.aria.weatherMainlyClear,
      2 => t.aria.weatherPartlyCloudy,
      3 => t.aria.weatherOvercast,
      45 => t.aria.weatherFog,
      48 => t.aria.weatherDepositingRimeFog,
      51 => t.aria.weatherLightDrizzle,
      53 => t.aria.weatherModerateDrizzle,
      55 => t.aria.weatherDenseDrizzle,
      56 || 57 => t.aria.weatherFreezingDrizzle,
      61 => t.aria.weatherSlightRain,
      63 => t.aria.weatherModerateRain,
      65 => t.aria.weatherHeavyRain,
      66 => t.aria.weatherLightFreezingRain,
      67 => t.aria.weatherHeavyFreezingRain,
      71 => t.aria.weatherSlightSnowFall,
      73 => t.aria.weatherModerateSnowFall,
      75 => t.aria.weatherHeavySnowFall,
      77 => t.aria.weatherSnowGrains,
      80 => t.aria.weatherSlightRainShowers,
      81 => t.aria.weatherModerateRainShowers,
      82 => t.aria.weatherViolentRainShowers,
      85 => t.aria.weatherSnowShowers,
      86 => t.aria.weatherHeavySnowShowers,
      95 => t.aria.weatherThunderstorm,
      96 => t.aria.weatherThunderstormWithHail,
      99 => t.aria.weatherSevereThunderstormWithHail,
      _ => t.aria.weatherUnknown,
    };
  }

  String _formatTemperature(double? value) {
    if (value == null || value.isNaN) return '--';
    return value.round().toString();
  }

  Future<void> _searchLocation(BuildContext context, WidgetRef ref) async {
    final query = await showTextFieldDialog(
      context,
      title: Text(t.aria.searchLocation),
      decoration: InputDecoration(hintText: t.aria.locationSearchHint),
    );
    final trimmedQuery = query?.trim();
    if (!context.mounted || trimmedQuery == null || trimmedQuery.isEmpty) {
      return;
    }
    final locations = await futureWithDialog(
      context,
      searchOpenMeteoLocations(
        ref.read(dioProvider),
        ref.read(externalInfoSettingsNotifierProvider),
        trimmedQuery,
      ),
    );
    if (!context.mounted || locations == null) return;
    if (locations.isEmpty) {
      await showMessageDialog(context, t.aria.locationSearchNoResults);
      return;
    }
    final selected = await showRadioDialog<OpenMeteoLocation>(
      context,
      title: Text(t.aria.searchLocation),
      header: Text(t.aria.locationSearchResults(count: locations.length)),
      values: locations,
      initialValue: locations.first,
      titleBuilder: (_, location) =>
          Text(buildOpenMeteoLocationLabel(location)),
      subtitleBuilder: (_, location) => Text(
        '${location.latitude.toStringAsFixed(2)}, '
        '${location.longitude.toStringAsFixed(2)}',
      ),
    );
    if (selected == null) return;
    await ref
        .read(externalInfoSettingsNotifierProvider.notifier)
        .update(
          (settings) => settings.copyWith(
            weatherLatitude: selected.latitude,
            weatherLongitude: selected.longitude,
            weatherLocationName: buildOpenMeteoLocationLabel(selected),
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(externalInfoSettingsNotifierProvider);
    final weatherAsync = ref.watch(openMeteoWeatherProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    useEffect(() {
      final interval = settings.weatherRefreshIntervalSec;
      if (interval <= 0) return null;
      final timer = Timer.periodic(Duration(seconds: interval), (_) {
        ref.invalidate(openMeteoWeatherProvider);
      });
      return timer.cancel;
    }, [settings.weatherRefreshIntervalSec]);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    t.aria.weatherForecast,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: t.aria.searchLocation,
                  onPressed: () => _searchLocation(context, ref),
                  icon: const Icon(Icons.search),
                ),
                IconButton(
                  tooltip: t.misskey.reload,
                  onPressed: () => ref.invalidate(openMeteoWeatherProvider),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            switch (weatherAsync) {
              AsyncValue(:final value?) => _WeatherContent(
                result: value,
                locale: locale,
                summaryBuilder: _summary,
                formatTemperature: _formatTemperature,
              ),
              AsyncValue() when weatherAsync.hasError => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text(t.misskey.error),
                      const SizedBox(height: 8.0),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(openMeteoWeatherProvider),
                        child: Text(t.misskey.retry),
                      ),
                    ],
                  ),
                ),
              ),
              _ => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24.0),
                  child: CircularProgressIndicator(),
                ),
              ),
            },
          ],
        ),
      ),
    );
  }
}

class const _MeteoconsIcon({
  required final String url,
  required final double width,
  required final double height,
  required final String semanticLabel,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dio = ref.watch(dioProvider);
    final snapshot = useFuture(
      useMemoized(() async {
        final response = await dio.get<String>(
          url,
          options: Options(responseType: ResponseType.plain),
        );
        return normalizeMeteoconsSvg(response.data ?? '');
      }, [url]),
    );
    final svg = snapshot.data;

    if (svg != null && svg.isNotEmpty) {
      return SvgPicture.string(
        svg,
        width: width,
        height: height,
        semanticsLabel: semanticLabel,
      );
    }
    if (snapshot.hasError) {
      return Icon(
        Icons.cloud_outlined,
        size: width,
        semanticLabel: semanticLabel,
      );
    }
    return SizedBox(width: width, height: height);
  }
}

class const _WeatherContent({
  required final OpenMeteoWeatherResult result,
  required final String locale,
  required final String Function(int weatherCode) summaryBuilder,
  required final String Function(double? value) formatTemperature,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(externalInfoSettingsNotifierProvider);
    final weather = result.weather;
    final locationName = settings.weatherLocationName.trim().isNotEmpty
        ? settings.weatherLocationName.trim()
        : '${settings.weatherLatitude.toStringAsFixed(2)}, '
              '${settings.weatherLongitude.toStringAsFixed(2)}';
    final updateTime = DateFormat.yMd(locale)
        .add_Hms()
        .format(result.fetchedAt);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: weather.daily.map((forecast) {
            final date = parseWeatherDate(forecast.date);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Column(
                  children: [
                    Text(
                      date == null
                          ? forecast.date
                          : '${date.month}/${date.day} '
                                '(${DateFormat.E(locale).format(date)})',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4.0),
                    _MeteoconsIcon(
                      url: weatherIconUrl(forecast.weatherCode),
                      width: 40.0,
                      height: 40.0,
                      semanticLabel: summaryBuilder(forecast.weatherCode),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      summaryBuilder(forecast.weatherCode),
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4.0),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text:
                                '${formatTemperature(forecast.temperatureMax)}°C',
                            style: const TextStyle(
                              color: Color(0xfff04715),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const TextSpan(text: ' / '),
                          TextSpan(
                            text:
                                '${formatTemperature(forecast.temperatureMin)}°C',
                            style: const TextStyle(color: Color(0xff0988e6)),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (settings.weatherShowFooterInfo) ...[
          const SizedBox(height: 12.0),
          Center(
            child: Text(
              formatWeatherFooter(
                format: settings.weatherFooterFormat,
                locationName: locationName,
                latitude: settings.weatherLatitude,
                longitude: settings.weatherLongitude,
                weather: weather,
                updateTime: updateTime,
                source: 'Open-Meteo.com',
              ),
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () =>
                  launchUrl(ref, Uri.parse(openMeteoAttributionUrl)),
              child: const Text('Open-Meteo.com'),
            ),
          ),
        ],
      ],
    );
  }
}
