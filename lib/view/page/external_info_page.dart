import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../dialog/external_info_settings_dialog.dart';
import '../widget/earthquake_history_card.dart';
import '../widget/earthquake_warning_card.dart';
import '../widget/weather_forecast_card.dart';

class const ExternalInfoPage({super.key}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t.aria.externalInformation),
        actions: [
          IconButton(
            tooltip: t.misskey.configure,
            onPressed: () => showExternalInfoSettingsDialog(context),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Center(
        child: SizedBox(
          width: maxContentWidth,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            children: [
              Card.filled(
                margin: const EdgeInsets.symmetric(vertical: 4.0),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.privacy_tip_outlined),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Text(
                          t.aria.externalInfoPrivacyDescription,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const WeatherForecastCard(),
              const EarthquakeHistoryCard(),
              const EarthquakeWarningCard(),
              const SizedBox(height: 16.0),
            ],
          ),
        ),
      ),
    );
  }
}
