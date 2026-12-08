import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/tab_settings.dart';
import '../model/tab_type.dart';
import 'general_settings_notifier_provider.dart';
import 'timeline_tabs_notifier_provider.dart';

part 'visible_timeline_tabs_provider.g.dart';

bool isHiddenTimelineTab(
  TabSettings tabSettings, {
  required bool hideLocalTimeLine,
  required bool hideSocialTimeLine,
  required bool hideGlobalTimeLine,
  required bool hideLists,
  required bool hideAntennas,
  required bool hideChannel,
}) {
  return switch (tabSettings.tabType) {
    TabType.localTimeline => hideLocalTimeLine,
    TabType.hybridTimeline => hideSocialTimeLine,
    TabType.globalTimeline => hideGlobalTimeLine,
    TabType.userList => hideLists,
    TabType.antenna => hideAntennas,
    TabType.channel => hideChannel,
    _ => false,
  };
}

@riverpod
List<TabSettings> visibleTimelineTabs(Ref ref) {
  final hidden = ref.watch(
    generalSettingsNotifierProvider.select(
      (settings) => (
        localTimeLine: settings.hideLocalTimeLine,
        socialTimeLine: settings.hideSocialTimeLine,
        globalTimeLine: settings.hideGlobalTimeLine,
        lists: settings.hideLists,
        antennas: settings.hideAntennas,
        channel: settings.hideChannel,
      ),
    ),
  );
  final tabs = ref.watch(timelineTabsNotifierProvider);
  return tabs
      .where(
        (tabSettings) => !isHiddenTimelineTab(
          tabSettings,
          hideLocalTimeLine: hidden.localTimeLine,
          hideSocialTimeLine: hidden.socialTimeLine,
          hideGlobalTimeLine: hidden.globalTimeLine,
          hideLists: hidden.lists,
          hideAntennas: hidden.antennas,
          hideChannel: hidden.channel,
        ),
      )
      .toList();
}
