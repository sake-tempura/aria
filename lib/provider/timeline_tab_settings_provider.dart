import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/tab_settings.dart';
import 'timeline_tab_index_notifier_provider.dart';
import 'visible_timeline_tabs_provider.dart';

part 'timeline_tab_settings_provider.g.dart';

@riverpod
TabSettings? timelineTabSettings(Ref ref) {
  final index = ref.watch(timelineTabIndexNotifierProvider);
  return ref.watch(
    visibleTimelineTabsProvider.select((tabs) => tabs.elementAtOrNull(index)),
  );
}
