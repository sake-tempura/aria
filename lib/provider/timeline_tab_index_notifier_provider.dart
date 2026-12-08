import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/tab_settings.dart';
import 'timeline_last_viewed_at_provider.dart';
import 'visible_timeline_tabs_provider.dart';

part 'timeline_tab_index_notifier_provider.g.dart';

@riverpod
class TimelineTabIndexNotifier extends _$TimelineTabIndexNotifier {
  TabSettings? _selectedTabSettings;

  @override
  int build() {
    final tabs = ref.watch(visibleTimelineTabsProvider);
    final previousTabSettings = _selectedTabSettings;
    if (previousTabSettings != null) {
      final previousTabIndex = switch (previousTabSettings.id) {
        final id? => tabs.indexWhere((tabSettings) => tabSettings.id == id),
        _ => tabs.indexOf(previousTabSettings),
      };
      if (previousTabIndex >= 0) {
        _selectedTabSettings = tabs[previousTabIndex];
        return previousTabIndex;
      }
    }

    int latestIndex = 0;
    DateTime latestDate = DateTime(0);
    for (final (index, tabSettings) in tabs.indexed) {
      final lastViewedAt = ref.read(timelineLastViewedAtProvider(tabSettings));
      if (lastViewedAt != null && lastViewedAt.isAfter(latestDate)) {
        latestIndex = index;
        latestDate = lastViewedAt;
      }
    }
    _selectedTabSettings = tabs.elementAtOrNull(latestIndex);
    return latestIndex;
  }

  void updateIndex(int index) {
    _selectedTabSettings = ref
        .read(visibleTimelineTabsProvider)
        .elementAtOrNull(index);
    state = index;
  }
}
