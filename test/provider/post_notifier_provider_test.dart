import 'package:aria/model/account.dart';
import 'package:aria/model/account_settings.dart';
import 'package:aria/model/tab_settings.dart';
import 'package:aria/model/tempura_capabilities.dart';
import 'package:aria/provider/account_settings_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/note_draft_repository_provider.dart';
import 'package:aria/provider/post_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/provider/tempura_capabilities_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_me_detailed.dart';
import '../test_util/dummy_note.dart';
import '../test_util/fake_note_draft_repository.dart';
import '../test_util/fake_shared_preferences.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'user');

  TempuraCapabilities capabilities({required bool scheduledDelete}) {
    return TempuraCapabilities(
      customTimeline: false,
      llmEndpoint: false,
      serverLlm: false,
      relayedUserLlm: false,
      directUserLlm: true,
      publicNonLtlNote: false,
      makePrivate: false,
      quoteMute: false,
      avatarDecorationMuting: false,
      followHistory: false,
      followRequestHistory: false,
      relays: false,
      multipartUpload: false,
      quotes: false,
      deliveryTargets: false,
      scheduledDelete: scheduledDelete,
      reactionStats: false,
      contactForm: false,
      inviteCheck: false,
      avatarDecorationSearch: false,
      antennaExtensions: false,
      serverOpenAIDestinationId: null,
    );
  }

  List<Override> baseOverrides({
    AccountSettings accountSettings = const AccountSettings(),
    Dio? dio,
    Map<String?, NoteDraft> savedDrafts = const {},
  }) {
    return [
      sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
      iNotifierProvider(
        account,
      ).overrideWithBuild((_, _) => dummyMeDetailed.copyWith(username: 'user')),
      accountSettingsNotifierProvider(account)
          .overrideWithValue(accountSettings),
      noteDraftRepositoryProvider.overrideWithValue(
        AsyncValue.data(FakeNoteDraftRepository(drafts: savedDrafts)),
      ),
      if (dio != null)
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
    ];
  }

  test('applies default scheduled delete to new drafts', () {
    final container = ProviderContainer.test(
      overrides: baseOverrides(
        accountSettings: const AccountSettings(
          defaultScheduledNoteDelete: true,
          defaultScheduledNoteDeleteTime: 3600000,
        ),
      ),
    );
    addTearDown(container.dispose);

    final draft = container.read(postNotifierProvider(account));

    expect(draft.scheduledDelete?.deleteAfter, 3600000);
    expect(draft.scheduledDelete?.deleteAt, isNull);
    expect(draft.scheduledDelete?.isScheduledForPrivate, isFalse);
  });

  test('sends deleteAfter when the server supports scheduled delete', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'notes/create',
      (server) => server.reply(200, {'createdNote': dummyNote}),
      data: {
        'visibility': 'public',
        'text': 'hello',
        'localOnly': false,
        'scheduledDelete': {
          'deleteAfter': 3600000,
          'isScheduledForPrivate': false,
        },
      },
    );
    final container = ProviderContainer.test(
      overrides: [
        ...baseOverrides(
          accountSettings: const AccountSettings(
            defaultScheduledNoteDelete: true,
            defaultScheduledNoteDeleteTime: 3600000,
          ),
          dio: dio,
        ),
        tempuraCapabilitiesProvider(account).overrideWithValue(
          AsyncValue.data(capabilities(scheduledDelete: true)),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(postNotifierProvider(account).notifier);
    notifier.setText('hello');
    await notifier.post();
  });

  test('strips scheduled delete when the server does not support it', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'notes/create',
      (server) => server.reply(200, {'createdNote': dummyNote}),
      data: {'visibility': 'public', 'text': 'hello', 'localOnly': false},
    );
    final container = ProviderContainer.test(
      overrides: [
        ...baseOverrides(
          accountSettings: const AccountSettings(
            defaultScheduledNoteDelete: true,
            defaultScheduledNoteDeleteTime: 3600000,
          ),
          dio: dio,
        ),
        tempuraCapabilitiesProvider(account).overrideWithValue(
          const AsyncValue.data(TempuraCapabilities.unsupported),
        ),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(postNotifierProvider(account).notifier);
    notifier.setText('hello');
    await notifier.post();
  });

  test('keeps scheduled delete disabled when switching tabs', () async {
    final container = ProviderContainer.test(
      overrides: baseOverrides(
        accountSettings: const AccountSettings(
          defaultScheduledNoteDelete: true,
          defaultScheduledNoteDeleteTime: 3600000,
        ),
      ),
    );
    addTearDown(container.dispose);

    final notifier = container.read(postNotifierProvider(account).notifier);
    notifier.setText('hello');
    notifier.setScheduledDelete(null);

    final tab = TabSettings.homeTimeline(account);
    await notifier.switchTab(tab, tab);

    final draft = container.read(postNotifierProvider(account));
    expect(draft.text, 'hello');
    expect(draft.scheduledDelete, isNull);
  });

  test('merges scheduled delete from a saved tab draft', () async {
    final savedDraft = NoteDraft(
      id: 'saved',
      createdAt: DateTime(2024),
      userId: 'user',
      user: const UserLite(id: 'user', username: 'user'),
      visibility: NoteVisibility.public,
      cw: 'cw',
      scheduledDelete: const NotesScheduledDelete(
        deleteAfter: 3600000,
        isScheduledForPrivate: false,
      ),
    );
    final container = ProviderContainer.test(
      overrides: baseOverrides(savedDrafts: {'target': savedDraft}),
    );
    addTearDown(container.dispose);

    final notifier = container.read(postNotifierProvider(account).notifier);
    notifier.setText('hello');

    final previousTab = TabSettings.homeTimeline(account);
    final nextTab = TabSettings.homeTimeline(account).copyWith(id: 'target');
    await notifier.switchTab(previousTab, nextTab);

    final draft = container.read(postNotifierProvider(account));
    expect(draft.text, 'hello');
    expect(draft.cw, 'cw');
    expect(draft.scheduledDelete?.deleteAfter, 3600000);
  });
}
