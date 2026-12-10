import 'dart:convert';

import 'package:aria/model/account.dart';
import 'package:aria/model/tab_settings.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/provider/timeline_tabs_notifier_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../test_util/fake_shared_preferences.dart';

void main() {
  test('migrates legacy custom timeline sensitive exclusion to soft mute', () {
    const account = Account(host: 'misskey.tld', username: 'user');
    final json = TabSettings.homeTimeline(account).toJson();
    json['customTimelineExcludeSensitive'] = true;
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(
          FakeSharedPreferences({
            'timelineTabs': [jsonEncode(json)],
          }),
        ),
      ],
    );
    addTearDown(container.dispose);

    final tabs = container.read(timelineTabsNotifierProvider);
    expect(tabs, hasLength(1));
    expect(tabs.single.withSensitive, isFalse);
  });
}
