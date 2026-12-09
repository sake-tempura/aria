import 'dart:convert';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../../model/external_info_settings.dart';
import '../../provider/earthquake_warning_service_provider.dart';
import '../../provider/external_info_settings_notifier_provider.dart';
import '../../util/earthquake_warning.dart';
import '../dialog/text_field_dialog.dart';

class const EarthquakeWarningSettingsPage({super.key})
    extends HookConsumerWidget {
  static const regions = [
    'hokkaido',
    'tohoku',
    'kanto',
    'chubu',
    'kinki',
    'chugoku',
    'shikoku',
    'kyushu',
  ];

  String _regionLabel(String region) {
    return switch (region) {
      'hokkaido' => t.aria.earthquakeWarningRegionHokkaido,
      'tohoku' => t.aria.earthquakeWarningRegionTohoku,
      'kanto' => t.aria.earthquakeWarningRegionKanto,
      'chubu' => t.aria.earthquakeWarningRegionChubu,
      'kinki' => t.aria.earthquakeWarningRegionKinki,
      'chugoku' => t.aria.earthquakeWarningRegionChugoku,
      'shikoku' => t.aria.earthquakeWarningRegionShikoku,
      _ => t.aria.earthquakeWarningRegionKyushu,
    };
  }

  Future<void> _editNumber(
    BuildContext context,
    String title,
    String initialValue,
    void Function(int value) onSubmit,
  ) async {
    final result = await showTextFieldDialog(
      context,
      title: Text(title),
      initialText: initialValue,
    );
    final value = int.tryParse(result ?? '');
    if (value != null) onSubmit(value);
  }

  Future<void> _showLogs(
    BuildContext context,
    EarthquakeWarningService service,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.aria.earthquakeWarningOpenLogs),
        content: SizedBox(
          width: 600,
          height: 500,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              service.connectionLogs,
              service.dataLogs,
            ]),
            builder: (context, _) => ListView(
              children: [
                Text(
                  t.aria.earthquakeWarningConnectionLogs,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (service.connectionLogs.value.isEmpty)
                  Text(t.aria.earthquakeWarningNoLogs)
                else
                  for (final entry in service.connectionLogs.value)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Text(
                        '${entry.timestamp.toIso8601String()} [${entry.type}] ${entry.message}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                const Divider(),
                Text(
                  t.aria.earthquakeWarningDataLogs,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (service.dataLogs.value.isEmpty)
                  Text(t.aria.earthquakeWarningNoLogs)
                else
                  for (final entry in service.dataLogs.value)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                      child: Text(
                        '${entry.timestamp.toIso8601String()} [${entry.type}] ${jsonEncode(entry.data)}',
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: service.clearLogs,
            child: Text(t.aria.earthquakeWarningClearLogs),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t.misskey.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(externalInfoSettingsNotifierProvider);
    final service = ref.watch(earthquakeWarningServiceProvider);
    useListenable(service.connectionState);
    useListenable(service.connectionLogs);
    useListenable(service.dataLogs);

    void update(
      ExternalInfoSettings Function(ExternalInfoSettings settings) update,
    ) {
      ref.read(externalInfoSettingsNotifierProvider.notifier).update(update);
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.earthquakeWarningSettings)),
      body: Center(
        child: SizedBox(
          width: maxContentWidth,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            children: [
              SwitchListTile(
                value: settings.enableEarthquakeWarning,
                onChanged: (value) => update(
                  (settings) =>
                      settings.copyWith(enableEarthquakeWarning: value),
                ),
                title: Text(t.aria.earthquakeWarningEnable),
                subtitle: Text(t.aria.earthquakeWarningEnableCaption),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 4.0),
                child: Text(
                  t.aria.earthquakeWarningAdditionalFeeds,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              SwitchListTile(
                value: settings.enableTsunamiWarning,
                onChanged: (value) => update(
                  (settings) => settings.copyWith(enableTsunamiWarning: value),
                ),
                title: Text(t.aria.earthquakeWarningTsunamiWarning),
                subtitle: Text(t.aria.earthquakeWarningTsunamiWarningCaption),
              ),
              SwitchListTile(
                value: settings.enableTsunamiForecastNotification,
                onChanged: settings.enableTsunamiWarning
                    ? (value) => update(
                        (settings) => settings.copyWith(
                          enableTsunamiForecastNotification: value,
                        ),
                      )
                    : null,
                title: Text(
                  t.aria.earthquakeWarningTsunamiForecastNotification,
                ),
                subtitle: Text(
                  t.aria.earthquakeWarningTsunamiForecastNotificationCaption,
                ),
              ),
              SwitchListTile(
                value: settings.enableEarthquakeInfoNotification,
                onChanged: (value) => update(
                  (settings) => settings.copyWith(
                    enableEarthquakeInfoNotification: value,
                  ),
                ),
                title: Text(t.aria.earthquakeWarningEarthquakeInfoNotification),
                subtitle: Text(
                  t.aria.earthquakeWarningEarthquakeInfoNotificationCaption,
                ),
              ),
              SwitchListTile(
                value: settings.enableSpecialEqNotification,
                onChanged: (value) => update(
                  (settings) =>
                      settings.copyWith(enableSpecialEqNotification: value),
                ),
                title: Text(t.aria.earthquakeWarningSpecialEqNotification),
                subtitle: Text(
                  t.aria.earthquakeWarningSpecialEqNotificationCaption,
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.crisis_alert),
                title: Text(t.aria.earthquakeWarningIntensityThreshold),
                subtitle: Text(settings.earthquakeWarningIntensity),
                onTap: () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (context) => SimpleDialog(
                      title: Text(t.aria.earthquakeWarningIntensityThreshold),
                      children: [
                        for (final intensity in earthquakeWarningIntensityOrder)
                          SimpleDialogOption(
                            onPressed: () =>
                                Navigator.of(context).pop(intensity),
                            child: Text(intensity),
                          ),
                      ],
                    ),
                  );
                  if (selected != null) {
                    update(
                      (settings) => settings.copyWith(
                        earthquakeWarningIntensity: selected,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.style),
                title: Text(t.aria.earthquakeWarningNotificationStyle),
                subtitle: Text(
                  switch (settings.earthquakeWarningNotificationStyle) {
                    'simple' => t.aria.earthquakeWarningNotificationStyleSimple,
                    'detailed' =>
                      t.aria.earthquakeWarningNotificationStyleDetailed,
                    _ => t.aria.earthquakeWarningNotificationStyleStandard,
                  },
                ),
                onTap: () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (context) => SimpleDialog(
                      title: Text(t.aria.earthquakeWarningNotificationStyle),
                      children: [
                        for (final style in ['simple', 'standard', 'detailed'])
                          SimpleDialogOption(
                            onPressed: () => Navigator.of(context).pop(style),
                            child: Text(switch (style) {
                              'simple' =>
                                t.aria.earthquakeWarningNotificationStyleSimple,
                              'detailed' =>
                                t
                                    .aria
                                    .earthquakeWarningNotificationStyleDetailed,
                              _ =>
                                t
                                    .aria
                                    .earthquakeWarningNotificationStyleStandard,
                            }),
                          ),
                      ],
                    ),
                  );
                  if (selected != null) {
                    update(
                      (settings) => settings.copyWith(
                        earthquakeWarningNotificationStyle: selected,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer),
                title: Text(t.aria.earthquakeWarningToastDuration),
                subtitle: Text(
                  settings.earthquakeWarningToastDurationMs.toString(),
                ),
                onTap: () => _editNumber(
                  context,
                  t.aria.earthquakeWarningToastDuration,
                  settings.earthquakeWarningToastDurationMs.toString(),
                  (value) => update(
                    (settings) => settings.copyWith(
                      earthquakeWarningToastDurationMs: value,
                    ),
                  ),
                ),
              ),
              SwitchListTile(
                value: settings.enableEarthquakeWarningTts,
                onChanged: (value) => update(
                  (settings) =>
                      settings.copyWith(enableEarthquakeWarningTts: value),
                ),
                title: Text(t.aria.earthquakeWarningEnableTts),
              ),
              if (settings.enableEarthquakeWarningTts) ...[
                ListTile(
                  leading: const Icon(Icons.speed),
                  title: Text(t.aria.earthquakeWarningTtsRate),
                  subtitle: Text(settings.earthquakeWarningTtsRate.toString()),
                  onTap: () async {
                    final result = await showTextFieldDialog(
                      context,
                      title: Text(t.aria.earthquakeWarningTtsRate),
                      initialText: settings.earthquakeWarningTtsRate.toString(),
                    );
                    final value = double.tryParse(result ?? '');
                    if (value != null) {
                      update(
                        (settings) =>
                            settings.copyWith(earthquakeWarningTtsRate: value),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.record_voice_over),
                  title: Text(t.aria.earthquakeWarningTtsVoice),
                  subtitle: Text(
                    settings.earthquakeWarningTtsVoice?.isNotEmpty == true
                        ? settings.earthquakeWarningTtsVoice!
                        : t.misskey.notSet,
                  ),
                  onTap: () async {
                    final result = await showTextFieldDialog(
                      context,
                      title: Text(t.aria.earthquakeWarningTtsVoice),
                      initialText: settings.earthquakeWarningTtsVoice ?? '',
                    );
                    if (result != null) {
                      update(
                        (settings) => settings.copyWith(
                          earthquakeWarningTtsVoice: result.trim().isEmpty
                              ? null
                              : result.trim(),
                        ),
                      );
                    }
                  },
                ),
              ],
              SwitchListTile(
                value: settings.earthquakeWarningIgnoreTraining,
                onChanged: (value) => update(
                  (settings) =>
                      settings.copyWith(earthquakeWarningIgnoreTraining: value),
                ),
                title: Text(t.aria.earthquakeWarningIgnoreTraining),
              ),
              SwitchListTile(
                value: settings.earthquakeWarningConnectionNotify,
                onChanged: (value) => update(
                  (settings) => settings.copyWith(
                    earthquakeWarningConnectionNotify: value,
                  ),
                ),
                title: Text(t.aria.earthquakeWarningConnectionNotify),
              ),
              ListTile(
                leading: const Icon(Icons.text_snippet),
                title: Text(t.aria.earthquakeWarningLogLevel),
                subtitle: Text(switch (settings.earthquakeWarningLogLevel) {
                  'none' => t.aria.earthquakeWarningLogLevelNone,
                  'detailed' => t.aria.earthquakeWarningLogLevelDetailed,
                  _ => t.aria.earthquakeWarningLogLevelBasic,
                }),
                onTap: () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (context) => SimpleDialog(
                      title: Text(t.aria.earthquakeWarningLogLevel),
                      children: [
                        for (final level in ['none', 'basic', 'detailed'])
                          SimpleDialogOption(
                            onPressed: () => Navigator.of(context).pop(level),
                            child: Text(switch (level) {
                              'none' => t.aria.earthquakeWarningLogLevelNone,
                              'detailed' =>
                                t.aria.earthquakeWarningLogLevelDetailed,
                              _ => t.aria.earthquakeWarningLogLevelBasic,
                            }),
                          ),
                      ],
                    ),
                  );
                  if (selected != null) {
                    update(
                      (settings) => settings.copyWith(
                        earthquakeWarningLogLevel: selected,
                      ),
                    );
                  }
                },
              ),
              SwitchListTile(
                value: settings.enableEarthquakeWarningRegionFilter,
                onChanged: (value) => update(
                  (settings) => settings.copyWith(
                    enableEarthquakeWarningRegionFilter: value,
                  ),
                ),
                title: Text(t.aria.earthquakeWarningEnableRegionFilter),
              ),
              if (settings.enableEarthquakeWarningRegionFilter)
                for (final region in regions)
                  CheckboxListTile(
                    value: settings.earthquakeWarningRegionFilter.contains(
                      region,
                    ),
                    onChanged: (value) => update((settings) {
                      final regions = [
                        ...settings.earthquakeWarningRegionFilter,
                      ];
                      if (value ?? false) {
                        if (!regions.contains(region)) regions.add(region);
                      } else {
                        regions.remove(region);
                      }
                      return settings.copyWith(
                        earthquakeWarningRegionFilter: regions,
                      );
                    }),
                    title: Text(_regionLabel(region)),
                  ),
              ListTile(
                leading: const Icon(Icons.filter_alt),
                title: Text(t.aria.earthquakeWarningReportFilterMode),
                subtitle: Text(
                  switch (settings.earthquakeWarningReportFilterMode) {
                    'nth' => t.aria.earthquakeWarningReportFilterNth,
                    'final' => t.aria.earthquakeWarningReportFilterFinal,
                    'both' => t.aria.earthquakeWarningReportFilterBoth,
                    _ => t.aria.earthquakeWarningReportFilterAny,
                  },
                ),
                onTap: () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (context) => SimpleDialog(
                      title: Text(t.aria.earthquakeWarningReportFilterMode),
                      children: [
                        for (final mode in ['any', 'nth', 'final', 'both'])
                          SimpleDialogOption(
                            onPressed: () => Navigator.of(context).pop(mode),
                            child: Text(switch (mode) {
                              'nth' => t.aria.earthquakeWarningReportFilterNth,
                              'final' =>
                                t.aria.earthquakeWarningReportFilterFinal,
                              'both' =>
                                t.aria.earthquakeWarningReportFilterBoth,
                              _ => t.aria.earthquakeWarningReportFilterAny,
                            }),
                          ),
                      ],
                    ),
                  );
                  if (selected != null) {
                    update(
                      (settings) => settings.copyWith(
                        earthquakeWarningReportFilterMode: selected,
                      ),
                    );
                  }
                },
              ),
              if (settings.earthquakeWarningReportFilterMode == 'nth' ||
                  settings.earthquakeWarningReportFilterMode == 'both')
                ListTile(
                  leading: const Icon(Icons.format_list_numbered),
                  title: Text(t.aria.earthquakeWarningReportNumber),
                  subtitle: Text(
                    settings.earthquakeWarningReportNumber?.toString() ??
                        t.misskey.notSet,
                  ),
                  onTap: () => _editNumber(
                    context,
                    t.aria.earthquakeWarningReportNumber,
                    settings.earthquakeWarningReportNumber?.toString() ?? '',
                    (value) => update(
                      (settings) => settings.copyWith(
                        earthquakeWarningReportNumber: value,
                      ),
                    ),
                  ),
                ),
              if (settings.earthquakeWarningReportFilterMode == 'final' ||
                  settings.earthquakeWarningReportFilterMode == 'both')
                SwitchListTile(
                  value: settings.earthquakeWarningFinalOnly,
                  onChanged: (value) => update(
                    (settings) =>
                        settings.copyWith(earthquakeWarningFinalOnly: value),
                  ),
                  title: Text(t.aria.earthquakeWarningFinalOnly),
                ),
              ListTile(
                leading: const Icon(Icons.av_timer),
                title: Text(t.aria.earthquakeWarningThrottleTime),
                subtitle: Text(
                  settings.earthquakeWarningThrottleTimeSec.toString(),
                ),
                onTap: () => _editNumber(
                  context,
                  t.aria.earthquakeWarningThrottleTime,
                  settings.earthquakeWarningThrottleTimeSec.toString(),
                  (value) => update(
                    (settings) => settings.copyWith(
                      earthquakeWarningThrottleTimeSec: value,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text(t.aria.earthquakeWarningOpenLogs),
                trailing: const Icon(Icons.navigate_next),
                onTap: () => _showLogs(context, service),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(t.aria.earthquakeWarningSendTest),
                onTap: service.testNotification,
              ),
              const SizedBox(height: 16.0),
            ],
          ),
        ),
      ),
    );
  }
}
