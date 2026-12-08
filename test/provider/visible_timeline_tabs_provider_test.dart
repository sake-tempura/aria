import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/model/tab_settings.dart';
import 'package:aria/model/tab_type.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/timeline_tabs_notifier_provider.dart';
import 'package:aria/provider/visible_timeline_tabs_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'user');
  final tabs = [
    TabSettings.homeTimeline(account),
    TabSettings.localTimeline(account),
    const TabSettings(tabType: TabType.hybridTimeline, account: account),
    TabSettings.globalTimeline(account),
    TabSettings.userList(account, 'list'),
    TabSettings.antenna(account, 'antenna'),
    TabSettings.channel(account, 'channel'),
    TabSettings.mention(account),
  ];

  ProviderContainer createContainer(GeneralSettings generalSettings) {
    return ProviderContainer.test(
      overrides: [
        generalSettingsNotifierProvider.overrideWithValue(generalSettings),
        timelineTabsNotifierProvider.overrideWithValue(tabs),
      ],
    );
  }

  test('returns all tabs by default', () {
    final container = createContainer(const GeneralSettings());
    addTearDown(container.dispose);

    expect(container.read(visibleTimelineTabsProvider), tabs);
  });

  test('hides only configured timeline and tab types', () {
    final container = createContainer(
      const GeneralSettings(
        hideLocalTimeLine: true,
        hideSocialTimeLine: true,
        hideGlobalTimeLine: true,
        hideLists: true,
        hideAntennas: true,
        hideChannel: true,
      ),
    );
    addTearDown(container.dispose);

    expect(container.read(visibleTimelineTabsProvider), [tabs[0], tabs[7]]);
  });

  test('keeps generic custom tabs visible', () {
    const customTab = TabSettings(
      tabType: TabType.custom,
      account: account,
      endpoint: 'notes/local-timeline',
    );
    final container = ProviderContainer.test(
      overrides: [
        generalSettingsNotifierProvider.overrideWithValue(
          const GeneralSettings(hideLocalTimeLine: true),
        ),
        timelineTabsNotifierProvider.overrideWithValue([customTab]),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(visibleTimelineTabsProvider), [customTab]);
  });
}
