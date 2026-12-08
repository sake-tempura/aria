import 'dart:convert';

import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/model/tab_settings.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/provider/timeline_tab_index_notifier_provider.dart';
import 'package:aria/provider/visible_timeline_tabs_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../test_util/fake_shared_preferences.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'user');
  final home = TabSettings.homeTimeline(account).copyWith(id: 'home');
  final local = TabSettings.localTimeline(account).copyWith(id: 'local');
  final global = TabSettings.globalTimeline(account).copyWith(id: 'global');

  ProviderContainer createContainer() {
    return ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          FakeSharedPreferences({
            'generalSettings': jsonEncode(const GeneralSettings().toJson()),
            'timelineTabs': [
              jsonEncode(home.toJson()),
              jsonEncode(local.toJson()),
              jsonEncode(global.toJson()),
            ],
          }),
        ),
      ],
    );
  }

  test(
    'keeps the selected tab when unrelated hidden settings change',
    () async {
      final container = createContainer();
      addTearDown(container.dispose);
      final subscription = container.listen(
        timelineTabIndexNotifierProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      container.read(timelineTabIndexNotifierProvider.notifier).updateIndex(2);
      expect(container.read(timelineTabIndexNotifierProvider), 2);

      await container
          .read(generalSettingsNotifierProvider.notifier)
          .setHideLists(true);

      expect(container.read(visibleTimelineTabsProvider), [
        home,
        local,
        global,
      ]);
      expect(container.read(timelineTabIndexNotifierProvider), 2);
    },
  );

  test('follows the selected tab when earlier tabs are hidden', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(
      timelineTabIndexNotifierProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);

    container.read(timelineTabIndexNotifierProvider.notifier).updateIndex(2);
    await container
        .read(generalSettingsNotifierProvider.notifier)
        .setHideLocalTimeLine(true);

    expect(container.read(visibleTimelineTabsProvider), [home, global]);
    expect(container.read(timelineTabIndexNotifierProvider), 1);
  });

  test('falls back when the selected tab is hidden', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    final subscription = container.listen(
      timelineTabIndexNotifierProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);

    container.read(timelineTabIndexNotifierProvider.notifier).updateIndex(2);
    await container
        .read(generalSettingsNotifierProvider.notifier)
        .setHideGlobalTimeLine(true);

    expect(container.read(visibleTimelineTabsProvider), [home, local]);
    expect(container.read(timelineTabIndexNotifierProvider), 0);
  });
}
