import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../provider/earthquake_warning_service_provider.dart';
import '../../provider/external_info_settings_notifier_provider.dart';

class const EarthquakeWarningCard({super.key}) extends HookConsumerWidget {
  String _statusText(EarthquakeWarningConnectionStatus status) {
    return switch (status) {
      EarthquakeWarningConnectionStatus.disabled =>
        t.aria.earthquakeWarningStatusDisabled,
      EarthquakeWarningConnectionStatus.connecting =>
        t.aria.earthquakeWarningStatusConnecting,
      EarthquakeWarningConnectionStatus.connected =>
        t.aria.earthquakeWarningStatusConnected,
      EarthquakeWarningConnectionStatus.reconnecting =>
        t.aria.earthquakeWarningStatusReconnecting,
      EarthquakeWarningConnectionStatus.suspended =>
        t.aria.earthquakeWarningStatusSuspended,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(externalInfoSettingsNotifierProvider);
    final service = ref.watch(earthquakeWarningServiceProvider);
    useListenable(service.connectionState);
    final snapshot = service.connectionState.value;

    return Card.filled(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.crisis_alert),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    t.aria.earthquakeWarning,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Switch(
                  value: settings.enableEarthquakeWarning,
                  onChanged: (value) => ref
                      .read(externalInfoSettingsNotifierProvider.notifier)
                      .update(
                        (settings) =>
                            settings.copyWith(enableEarthquakeWarning: value),
                      ),
                ),
              ],
            ),
            Text(
              t.aria.earthquakeWarningEnableCaption,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8.0),
            Text(
              '${t.aria.earthquakeWarningConnectionStatus}: '
              '${_statusText(snapshot.status)}'
              '${snapshot.reconnectAttempt > 0 ? ' (${snapshot.reconnectAttempt})' : ''}',
            ),
            if (snapshot.lastError != null)
              Text(
                snapshot.lastError!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () =>
                      context.push('/external-info/earthquake-warning'),
                  icon: const Icon(Icons.settings),
                  label: Text(t.misskey.settings),
                ),
                TextButton.icon(
                  onPressed: service.testNotification,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(t.aria.earthquakeWarningSendTest),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
