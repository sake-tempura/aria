import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/model/tempura_capabilities.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/meta_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/note_draft_repository_provider.dart';
import 'package:aria/provider/note_notifier_provider.dart';
import 'package:aria/provider/post_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/provider/tempura_capabilities_provider.dart';
import 'package:aria/repository/note_draft_repository.dart';
import 'package:aria/view/widget/post_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/dummy_me_detailed.dart';
import '../../test_util/dummy_note.dart';
import '../../test_util/dummy_note_draft.dart';
import '../../test_util/fake_note_draft_repository.dart';
import '../../test_util/fake_shared_preferences.dart';

class RecordingNoteDraftRepository extends FakeNoteDraftRepository {
  final deletedKeys = <String>[];

  @override
  Future<void> deleteDraft({
    required Account account,
    String? tabId,
    String? replyId,
    String? renoteId,
    String? channelId,
  }) async {
    deletedKeys.add(
      'tab=$tabId,reply=$replyId,renote=$renoteId,channel=$channelId',
    );
  }
}

Future<void> setupPostForm(
  WidgetTester tester, {
  GeneralSettings generalSettings = const GeneralSettings(),
  TempuraCapabilities capabilities = TempuraCapabilities.unsupported,
  TextEditingController? controller,
  NoteDraft? initialDraft,
  NoteDraftRepository? noteDraftRepository,
  List<Override> overrides = const [],
}) async {
  const account = Account(host: 'misskey.tld', username: 'testuser');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        generalSettingsNotifierProvider.overrideWithValue(generalSettings),
        iNotifierProvider(
          account,
        ).overrideWithBuild((_, _) => dummyMeDetailed.copyWith(id: 'testuser')),
        metaNotifierProvider(account.host)
            .overrideWithBuild((_, _) => const MetaResponse()),
        misskeyProvider(account)
            .overrideWithValue(Misskey(serverUrl: Uri.https(account.host))),
        noteDraftRepositoryProvider.overrideWithValue(
          AsyncValue.data(noteDraftRepository ?? FakeNoteDraftRepository()),
        ),
        postNotifierProvider(account)
            .overrideWithBuild((_, _) => initialDraft ?? dummyNoteDraft),
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
        endpointsNotifierProvider(account.host)
            .overrideWithBuild((_, _) => <String>[]),
        tempuraCapabilitiesProvider(account)
            .overrideWithValue(AsyncValue.data(capabilities)),
        ...overrides,
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 600,
              child: PostForm(account: account, controller: controller),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should show custom post form actions in order', (tester) async {
    await setupPostForm(
      tester,
      generalSettings: const GeneralSettings(
        postFormActions: ['useCw', 'poll', 'emoji'],
      ),
    );

    final icons = tester
        .widgetList<Icon>(find.byType(Icon))
        .map((icon) => icon.icon)
        .toList();
    final useCwIndex = icons.indexOf(Icons.visibility_off);
    final pollIndex = icons.indexOf(Icons.bar_chart);
    final emojiIndex = icons.indexOf(Icons.mood);
    expect(useCwIndex, isNonNegative);
    expect(pollIndex, greaterThan(useCwIndex));
    expect(emojiIndex, greaterThan(pollIndex));
    expect(icons, isNot(contains(Icons.add_photo_alternate)));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('should hide unavailable capability actions', (tester) async {
    await setupPostForm(tester);

    final icons = tester
        .widgetList<Icon>(find.byType(Icon))
        .map((icon) => icon.icon)
        .toList();
    expect(icons, isNot(contains(Icons.auto_delete)));
    expect(icons, isNot(contains(Icons.rate_review)));
    expect(icons, isNot(contains(Icons.dns)));
    expect(icons, isNot(contains(Icons.schedule)));
    expect(icons, contains(Icons.add_photo_alternate));
    expect(icons, contains(Icons.cloud_download));
    expect(icons, contains(Icons.palette));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('should insert an MFM function around the selection', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'hello');
    addTearDown(controller.dispose);
    await setupPostForm(
      tester,
      generalSettings: const GeneralSettings(
        postFormActions: ['addMfmFunction'],
      ),
      controller: controller,
      initialDraft: dummyNoteDraft.copyWith(text: 'hello'),
    );
    controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);

    await tester.tap(find.byIcon(Icons.palette));
    await tester.pumpAndSettle();
    await tester.tap(find.text('tada'));
    await tester.pumpAndSettle();

    expect(controller.text, r'$[tada hello]');
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('should toggle scheduled delete with the default duration', (
    tester,
  ) async {
    const account = Account(host: 'misskey.tld', username: 'testuser');
    const capabilities = TempuraCapabilities(
      customTimeline: false,
      llmEndpoint: false,
      serverLlm: false,
      relayedUserLlm: false,
      directUserLlm: false,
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
      scheduledDelete: true,
      reactionStats: false,
      contactForm: false,
      inviteCheck: false,
      avatarDecorationSearch: false,
      antennaExtensions: false,
      antennaTimelineSearch: false,
      antennaRemoveNote: false,
      serverOpenAIDestinationId: null,
    );
    await setupPostForm(
      tester,
      generalSettings: const GeneralSettings(
        postFormActions: ['scheduledNoteDelete'],
      ),
      capabilities: capabilities,
    );

    await tester.tap(find.byIcon(Icons.auto_delete));
    await tester.pumpAndSettle();
    var draft = tester.container().read(postNotifierProvider(account));
    expect(draft.scheduledDelete?.deleteAfter, 86400000);

    await tester.tap(find.byIcon(Icons.auto_delete));
    await tester.pumpAndSettle();
    draft = tester.container().read(postNotifierProvider(account));
    expect(draft.scheduledDelete, isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('should clear post content without resetting post settings', (
    tester,
  ) async {
    const account = Account(host: 'misskey.tld', username: 'testuser');
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    const scheduledDelete = NotesScheduledDelete(
      deleteAfter: 60000,
      isScheduledForPrivate: false,
    );
    await setupPostForm(
      tester,
      generalSettings: const GeneralSettings(postFormActions: ['clearPost']),
      controller: controller,
      initialDraft: dummyNoteDraft.copyWith(
        text: 'hello',
        cw: 'cw',
        hashtag: 'tag',
        scheduledDelete: scheduledDelete,
      ),
    );

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();

    final draft = tester.container().read(postNotifierProvider(account));
    expect(controller.text, isEmpty);
    expect(draft.text, isNull);
    expect(draft.cw, isNull);
    expect(draft.hashtag, isNull);
    expect(draft.scheduledDelete, same(scheduledDelete));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('should delete a quote draft by its original key when cleared', (
    tester,
  ) async {
    const account = Account(host: 'misskey.tld', username: 'testuser');
    final repository = RecordingNoteDraftRepository();
    await setupPostForm(
      tester,
      generalSettings: const GeneralSettings(postFormActions: ['clearPost']),
      initialDraft: dummyNoteDraft.copyWith(
        text: 'hello',
        renoteId: 'quoted-note',
        renote: dummyNote.copyWith(id: 'quoted-note'),
      ),
      noteDraftRepository: repository,
      overrides: [
        noteNotifierProvider(
          account,
          'quoted-note',
        ).overrideWithBuild((_, _) => dummyNote.copyWith(id: 'quoted-note')),
      ],
    );

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));

    expect(repository.deletedKeys, [
      'tab=null,reply=null,renote=quoted-note,channel=null',
    ]);
  });
}
