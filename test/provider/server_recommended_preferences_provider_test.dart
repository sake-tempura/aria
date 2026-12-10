import 'package:aria/model/account.dart';
import 'package:aria/model/account_settings.dart';
import 'package:aria/model/external_info_settings.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/model/image_compression_level.dart';
import 'package:aria/provider/account_settings_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/meta_notifier_provider.dart';
import 'package:aria/provider/external_info_settings_notifier_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/server_recommended_preferences_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_me_detailed.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'user');

  ProviderContainer createContainer({
    List<MetaRecommendedClientPreference> preferences = const [
      MetaRecommendedClientPreference(key: 'collapseRenotes', value: false),
      MetaRecommendedClientPreference(key: 'instanceTicker', value: 'always'),
      MetaRecommendedClientPreference(key: 'directRenote', value: true),
      MetaRecommendedClientPreference(
        key: 'defaultNoteVisibility',
        value: 'public_non_ltl',
      ),
    ],
    AccountSettings accountSettings = const AccountSettings(),
    bool canPublicNonLtlNote = false,
  }) {
    return ProviderContainer.test(
      overrides: [
        metaNotifierProvider(account.host).overrideWithBuild(
          (_, _) => MetaResponse(recommendedClientPreferences: preferences),
        ),
        generalSettingsNotifierProvider.overrideWithValue(
          const GeneralSettings(),
        ),
        externalInfoSettingsNotifierProvider.overrideWithValue(
          const ExternalInfoSettings(),
        ),
        accountSettingsNotifierProvider(account)
            .overrideWithValue(accountSettings),
        iNotifierProvider(account).overrideWithBuild(
          (_, _) => dummyMeDetailed.copyWith(
            policies: UserPolicies(canPublicNonLtlNote: canPublicNonLtlNote),
          ),
        ),
      ],
    );
  }

  test(
    'uses first valid supported entries and computes upstream-style hash',
    () {
      final container = createContainer();
      addTearDown(container.dispose);

      final result = container.read(
        serverRecommendedPreferencesProvider(account),
      );

      expect(result, isNotNull);
      expect(result!.entries.map((entry) => entry.key), [
        'collapseRenotes',
        'instanceTicker',
        'directRenote',
      ]);
      expect(result.entries.every((entry) => entry.differs), isTrue);
      expect(result.hash, '70i06r');
      expect(result.shouldPrompt, isTrue);
    },
  );

  test('does not prompt if the same hash is dismissed', () {
    final container = createContainer(
      accountSettings: const AccountSettings(
        serverRecommendedPreferencesDismissedHash: '70i06r',
      ),
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.differingEntries, isNotEmpty);
    expect(result.shouldPrompt, isFalse);
  });

  test('supports image compression level preference', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'defaultImageCompressionLevel',
          value: 3,
        ),
        MetaRecommendedClientPreference(
          key: 'defaultImageCompressionLevel',
          value: 4,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.single.key, 'defaultImageCompressionLevel');
    expect(result.entries.single.value, 3);
    expect(result.entries.single.differs, isTrue);
  });

  test('supports video compression level preference', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'defaultVideoCompressionLevel',
          value: 1,
        ),
        MetaRecommendedClientPreference(
          key: 'defaultVideoCompressionLevel',
          value: 4,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.single.key, 'defaultVideoCompressionLevel');
    expect(result.entries.single.value, 1);
    expect(result.entries.single.differs, isTrue);
  });

  test('legacy original upload preference compares as compression none', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'defaultImageCompressionLevel',
          value: 0,
        ),
      ],
      accountSettings: const AccountSettings(
        keepOriginalUploading: true,
        defaultImageCompressionLevel: ImageCompressionLevel.high,
      ),
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.single.key, 'defaultImageCompressionLevel');
    expect(result.entries.single.differs, isFalse);
  });

  test('supports scheduled note delete defaults', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'defaultScheduledNoteDelete',
          value: true,
        ),
        MetaRecommendedClientPreference(
          key: 'defaultScheduledNoteDeleteTime',
          value: 0,
        ),
        MetaRecommendedClientPreference(
          key: 'defaultScheduledNoteDeleteTime',
          value: 3600000,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.map((entry) => entry.key), [
      'defaultScheduledNoteDelete',
      'defaultScheduledNoteDeleteTime',
    ]);
    expect(result.entries.every((entry) => entry.differs), isTrue);
  });

  test('supports nyaize, like confirmation, visibility coloring, and ticker preferences', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(key: 'disableNoteNyaize', value: true),
        MetaRecommendedClientPreference(key: 'enableLikeConfirm', value: true),
        MetaRecommendedClientPreference(
          key: 'useNoteVisibilityColoring',
          value: true,
        ),
        MetaRecommendedClientPreference(
          key: 'showInstanceTickerSoftwareName',
          value: true,
        ),
        MetaRecommendedClientPreference(
          key: 'showInstanceTickerVersion',
          value: true,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.map((entry) => entry.key), [
      'disableNoteNyaize',
      'enableLikeConfirm',
      'useNoteVisibilityColoring',
      'showInstanceTickerSoftwareName',
      'showInstanceTickerVersion',
    ]);
    expect(result.entries.every((entry) => entry.differs), isTrue);
  });

  test('supports muted user anonymization preference', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'anonymizeMutedUsers',
          value: false,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.single.key, 'anonymizeMutedUsers');
    expect(result.entries.single.differs, isTrue);
  });

  test('supports reaction mute-aware filtering preference', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'reactionChecksMuting',
          value: false,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.single.key, 'reactionChecksMuting');
    expect(result.entries.single.differs, isTrue);
  });

  test('supports viewed renotes preference', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'enableViewedRenotes',
          value: true,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.single.key, 'enableViewedRenotes');
    expect(result.entries.single.differs, isTrue);
  });

  test('supports earthquake additional feed preferences', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(
          key: 'earthquakeWarningNotificationStyle',
          value: 'detailed',
        ),
        MetaRecommendedClientPreference(
          key: 'enableEarthquakeWarningTts',
          value: true,
        ),
        MetaRecommendedClientPreference(
          key: 'enableTsunamiWarning',
          value: false,
        ),
        MetaRecommendedClientPreference(
          key: 'enableEarthquakeInfoNotification',
          value: true,
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.map((entry) => entry.key), [
      'earthquakeWarningNotificationStyle',
      'enableEarthquakeWarningTts',
      'enableTsunamiWarning',
      'enableEarthquakeInfoNotification',
    ]);
    expect(result.entries.every((entry) => entry.differs), isTrue);
  });

  test('supports FxTwitter and post form preferences', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(key: 'defaultFxTwitterEmbedProvider'),
        MetaRecommendedClientPreference(
          key: 'useTextAreaAutoSize',
          value: true,
        ),
        MetaRecommendedClientPreference(key: 'chooseFileFrom', value: 'old'),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.map((entry) => entry.key), [
      'defaultFxTwitterEmbedProvider',
      'useTextAreaAutoSize',
      'chooseFileFrom',
    ]);
    expect(result.entries.every((entry) => entry.differs), isTrue);
    expect(result.entries.first.value, isNull);
  });

  test('compares FxTwitter providers after normalization', () {
    const entry = ServerRecommendedPreference(
      key: 'defaultFxTwitterEmbedProvider',
      value: 'Fx.Example.COM.',
      currentValue: 'fx.example.com',
    );

    expect(entry.differs, isFalse);
  });

  test('supports hidden timeline preferences', () {
    final container = createContainer(
      preferences: const [
        MetaRecommendedClientPreference(key: 'hideLocalTimeLine', value: true),
        MetaRecommendedClientPreference(key: 'hideSocialTimeLine', value: true),
        MetaRecommendedClientPreference(key: 'hideGlobalTimeLine', value: true),
        MetaRecommendedClientPreference(key: 'hideLists', value: true),
        MetaRecommendedClientPreference(key: 'hideAntennas', value: true),
        MetaRecommendedClientPreference(key: 'hideChannel', value: true),
      ],
    );
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(result, isNotNull);
    expect(result!.entries.map((entry) => entry.key), [
      'hideLocalTimeLine',
      'hideSocialTimeLine',
      'hideGlobalTimeLine',
      'hideLists',
      'hideAntennas',
      'hideChannel',
    ]);
    expect(result.entries.every((entry) => entry.differs), isTrue);
  });

  test('includes public non-LTL only when allowed by policies', () {
    final container = createContainer(canPublicNonLtlNote: true);
    addTearDown(container.dispose);

    final result = container.read(
      serverRecommendedPreferencesProvider(account),
    );

    expect(
      result!.entries.map((entry) => entry.key),
      contains('defaultNoteVisibility'),
    );
  });

  test('returns null for guests', () {
    const guest = Account(host: 'misskey.tld');
    final container = ProviderContainer.test(
      overrides: [
        metaNotifierProvider(guest.host).overrideWithBuild(
          (_, _) => const MetaResponse(
            recommendedClientPreferences: [
              MetaRecommendedClientPreference(
                key: 'collapseRenotes',
                value: false,
              ),
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(serverRecommendedPreferencesProvider(guest)), isNull);
  });
}
