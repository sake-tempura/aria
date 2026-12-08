import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../test_util/fake_shared_preferences.dart';

void main() {
  ProviderContainer createContainer() {
    return ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
      ],
    );
  }

  test('does not record viewed renotes while disabled', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    await container
        .read(generalSettingsNotifierProvider.notifier)
        .addViewedRenote('note');

    expect(
      container.read(generalSettingsNotifierProvider).viewedRenotes,
      isEmpty,
    );
  });

  test('deduplicates viewed renotes and moves them to the end', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(generalSettingsNotifierProvider.notifier);

    await notifier.setEnableViewedRenotes(true);
    await notifier.addViewedRenote('a');
    await notifier.addViewedRenote('b');
    await notifier.addViewedRenote('a');

    expect(container.read(generalSettingsNotifierProvider).viewedRenotes, [
      'b',
      'a',
    ]);
  });

  test('keeps only the latest 1000 viewed renotes', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(generalSettingsNotifierProvider.notifier);

    await notifier.setEnableViewedRenotes(true);
    for (var i = 0; i < 1001; i++) {
      await notifier.addViewedRenote('note$i');
    }

    final viewedRenotes = container
        .read(generalSettingsNotifierProvider)
        .viewedRenotes;
    expect(viewedRenotes, hasLength(1000));
    expect(viewedRenotes.first, 'note1');
    expect(viewedRenotes.last, 'note1000');
  });

  test('import preserves local viewed renotes and FxTwitter consent', () async {
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(generalSettingsNotifierProvider.notifier);

    await notifier.setEnableViewedRenotes(true);
    await notifier.addViewedRenote('local');
    await notifier.setFxTwitterEmbedWarningConfirmedProvider('fxtwitter.com');
    await notifier.import(
      const GeneralSettings(
        collapseRenotes: false,
        enableViewedRenotes: true,
        viewedRenotes: ['imported'],
        fxTwitterEmbedWarningConfirmedProvider: 'malicious.example.com',
      ),
    );

    final settings = container.read(generalSettingsNotifierProvider);
    expect(settings.collapseRenotes, isFalse);
    expect(settings.viewedRenotes, ['local']);
    expect(settings.fxTwitterEmbedWarningConfirmedProvider, 'fxtwitter.com');
  });
}
