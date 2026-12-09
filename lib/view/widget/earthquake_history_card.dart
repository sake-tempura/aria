import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../provider/external_info_provider.dart';
import '../../provider/external_info_settings_notifier_provider.dart';
import '../../util/earthquake.dart';

class const EarthquakeHistoryCard({super.key}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(externalInfoSettingsNotifierProvider);
    final earthquakesAsync = ref.watch(earthquakeHistoryProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();

    useEffect(() {
      final interval = settings.earthquakeRefreshIntervalSec;
      if (interval <= 0) return null;
      final timer = Timer.periodic(Duration(seconds: interval), (_) {
        ref.invalidate(earthquakeHistoryProvider);
      });
      return timer.cancel;
    }, [settings.earthquakeRefreshIntervalSec]);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.public),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    t.aria.earthquakeHistory,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: t.misskey.reload,
                  onPressed: () => ref.invalidate(earthquakeHistoryProvider),
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8.0),
            switch (earthquakesAsync) {
              AsyncValue(:final value?) when value.isNotEmpty => Column(
                children: [
                  for (final earthquake in value)
                    _EarthquakeListTile(earthquake: earthquake, locale: locale),
                ],
              ),
              AsyncValue(:final value?) when value.isEmpty => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(t.misskey.nothing),
                ),
              ),
              AsyncValue() when earthquakesAsync.hasError => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text(t.misskey.error),
                      const SizedBox(height: 8.0),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(earthquakeHistoryProvider),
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

class const _EarthquakeListTile({
  required final EarthquakeListEntry earthquake,
  required final String locale,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = earthquakeIntensityColorValue(earthquake.shindo);
    final backgroundColor = colors == null
        ? Theme.of(context).colorScheme.surfaceContainerHighest
        : Color(colors.$1);
    final foregroundColor = colors == null
        ? Theme.of(context).colorScheme.onSurface
        : Color(colors.$2);
    final date = parseJstDateTime(
      earthquake.timeFull.isNotEmpty ? earthquake.timeFull : earthquake.time,
    );
    final formattedDate = date.millisecondsSinceEpoch == 0
        ? (earthquake.timeFull.isNotEmpty
              ? earthquake.timeFull
              : earthquake.time)
        : DateFormat('yyyy/MM/dd HH:mm', locale).format(toJstClock(date));

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38.0,
            height: 38.0,
            alignment: Alignment.center,
            color: backgroundColor,
            child: Text(
              formatEarthquakeIntensity(earthquake.shindo),
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.bold,
                fontSize: 12.0,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  earthquake.location,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  formattedDate,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatEarthquakeMagnitude(earthquake.magnitude)),
              Text(
                '${t.aria.earthquakeDepth}: ${earthquake.depth}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
