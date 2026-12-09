import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/external_info_settings.dart';
import '../../provider/external_info_settings_notifier_provider.dart';

Future<void> showExternalInfoSettingsDialog(BuildContext context) {
  return showDialog(
    context: context,
    builder: (_) => const ExternalInfoSettingsDialog(),
  );
}

class const ExternalInfoSettingsDialog({super.key}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(externalInfoSettingsNotifierProvider);
    final latitudeController = useTextEditingController(
      text: settings.weatherLatitude.toString(),
    );
    final longitudeController = useTextEditingController(
      text: settings.weatherLongitude.toString(),
    );
    final locationNameController = useTextEditingController(
      text: settings.weatherLocationName,
    );
    final geocodingLanguageController = useTextEditingController(
      text: settings.weatherGeocodingLanguage,
    );
    final searchResultLimitController = useTextEditingController(
      text: settings.weatherSearchResultLimit.toString(),
    );
    final weatherModelController = useTextEditingController(
      text: settings.weatherModel,
    );
    final forecastDaysController = useTextEditingController(
      text: settings.weatherForecastDays.toString(),
    );
    final weatherRefreshController = useTextEditingController(
      text: settings.weatherRefreshIntervalSec.toString(),
    );
    final footerFormatController = useTextEditingController(
      text: settings.weatherFooterFormat,
    );
    final earthquakeApiUrlController = useTextEditingController(
      text: settings.earthquakeApiUrl,
    );
    final earthquakeRefreshController = useTextEditingController(
      text: settings.earthquakeRefreshIntervalSec.toString(),
    );
    final earthquakeHistoryCountController = useTextEditingController(
      text: settings.earthquakeHistoryCount.toString(),
    );
    final showFooterInfo = useState(settings.weatherShowFooterInfo);
    final validationError = useState(false);

    InputDecoration decoration(String label, [String? helper]) {
      return InputDecoration(labelText: label, helperText: helper);
    }

    Future<void> save() async {
      final latitude = double.tryParse(latitudeController.text.trim());
      final longitude = double.tryParse(longitudeController.text.trim());
      final searchResultLimit = int.tryParse(
        searchResultLimitController.text.trim(),
      );
      final forecastDays = int.tryParse(forecastDaysController.text.trim());
      final weatherRefresh = int.tryParse(weatherRefreshController.text.trim());
      final earthquakeRefresh = int.tryParse(
        earthquakeRefreshController.text.trim(),
      );
      final earthquakeHistoryCount = int.tryParse(
        earthquakeHistoryCountController.text.trim(),
      );
      final earthquakeApiUrl = Uri.tryParse(
        earthquakeApiUrlController.text.trim(),
      );
      final valid =
          latitude != null &&
          latitude >= -90.0 &&
          latitude <= 90.0 &&
          longitude != null &&
          longitude >= -180.0 &&
          longitude <= 180.0 &&
          geocodingLanguageController.text.trim().isNotEmpty &&
          searchResultLimit != null &&
          searchResultLimit >= 1 &&
          searchResultLimit <= 50 &&
          forecastDays != null &&
          forecastDays >= 1 &&
          forecastDays <= maxWeatherForecastDays &&
          weatherRefresh != null &&
          weatherRefresh >= 0 &&
          earthquakeRefresh != null &&
          earthquakeRefresh >= 0 &&
          earthquakeHistoryCount != null &&
          earthquakeHistoryCount >= 0 &&
          earthquakeHistoryCount <= 50 &&
          earthquakeApiUrl != null &&
          earthquakeApiUrl.host.isNotEmpty &&
          (earthquakeApiUrl.isScheme('http') ||
              earthquakeApiUrl.isScheme('https'));
      if (!valid) {
        validationError.value = true;
        return;
      }
      await ref
          .read(externalInfoSettingsNotifierProvider.notifier)
          .update(
            (settings) => settings.copyWith(
              weatherLatitude: latitude,
              weatherLongitude: longitude,
              weatherLocationName: locationNameController.text.trim(),
              weatherGeocodingLanguage: geocodingLanguageController.text.trim(),
              weatherSearchResultLimit: searchResultLimit,
              weatherModel: weatherModelController.text.trim(),
              weatherForecastDays: forecastDays,
              weatherRefreshIntervalSec: weatherRefresh,
              weatherShowFooterInfo: showFooterInfo.value,
              weatherFooterFormat: footerFormatController.text.trim().isEmpty
                  ? defaultWeatherFooterFormat
                  : footerFormatController.text,
              earthquakeApiUrl: earthquakeApiUrlController.text.trim(),
              earthquakeRefreshIntervalSec: earthquakeRefresh,
              earthquakeHistoryCount: earthquakeHistoryCount,
            ),
          );
      if (context.mounted) context.pop();
    }

    return Shortcuts(
      shortcuts: disablingTextShortcuts,
      child: AlertDialog(
        title: Text(t.aria.externalInfoSettings),
        scrollable: true,
        content: SizedBox(
          width: 560.0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (validationError.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Text(
                    t.aria.invalidExternalInfoSettings,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  t.aria.externalInfoPrivacyDescription,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Text(
                t.aria.weatherForecast,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: latitudeController,
                decoration: decoration(t.aria.latitude),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: longitudeController,
                decoration: decoration(t.aria.longitude),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: locationNameController,
                decoration: decoration(t.aria.locationName),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: geocodingLanguageController,
                decoration: decoration(t.aria.geocodingLanguage, 'ISO 639-1'),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: searchResultLimitController,
                decoration: decoration(t.aria.searchResultLimit, '1-50'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: weatherModelController,
                decoration: decoration(t.aria.weatherModel, 'jma_seamless'),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: forecastDaysController,
                decoration: decoration(t.aria.forecastDays, '1-3'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: weatherRefreshController,
                decoration: decoration(t.aria.refreshIntervalSeconds),
                keyboardType: TextInputType.number,
              ),
              SwitchListTile(
                title: Text(t.aria.showFooterInfo),
                value: showFooterInfo.value,
                onChanged: (value) => showFooterInfo.value = value,
                contentPadding: EdgeInsets.zero,
              ),
              TextField(
                controller: footerFormatController,
                decoration: decoration(
                  t.aria.footerFormat,
                  t.aria.footerFormatDescription,
                ),
                minLines: 1,
                maxLines: 3,
              ),
              const SizedBox(height: 24.0),
              Text(
                t.aria.earthquakeHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: earthquakeApiUrlController,
                decoration: decoration(t.aria.earthquakeApiUrl),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: earthquakeRefreshController,
                decoration: decoration(t.aria.refreshIntervalSeconds),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: earthquakeHistoryCountController,
                decoration: decoration(t.aria.historyCount, '0-50'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(onPressed: save, child: Text(t.misskey.save)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerLowest,
            ),
            onPressed: () => context.pop(),
            child: Text(t.misskey.cancel),
          ),
        ],
      ),
    );
  }
}
