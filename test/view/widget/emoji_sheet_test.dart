import 'package:aria/i18n/strings.g.dart';
import 'package:aria/model/account.dart';
import 'package:aria/model/account_settings.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/account_settings_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/note_notifier_provider.dart';
import 'package:aria/provider/server_url_notifier_provider.dart';
import 'package:aria/view/widget/emoji_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/dummy_note.dart';

void main() {
  testWidgets('should add the exact remote custom emoji reaction', (
    tester,
  ) async {
    const account = Account(host: 'misskey.tld', username: 'testuser');
    const reaction = ':emoji@misskey2.tld:';
    final note = dummyNote.copyWith(
      id: 'test',
      reactions: {reaction: 1},
      reactionEmojis: {
        'emoji@misskey2.tld': 'https://misskey2.tld/emoji/emoji.webp',
      },
      myReaction: '❤',
      myReactions: ['❤'],
    );
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'notes/reactions/create',
      (server) => server.reply(200, null),
      data: {'noteId': 'test', 'reaction': reaction},
    );
    dioAdapter.onPost(
      'notes/show',
      (server) => server.reply(
        200,
        note.copyWith(
          reactions: {reaction: 2, '❤': 1},
          myReaction: reaction,
          myReactions: ['❤', reaction],
        ),
      ),
      data: {'noteId': 'test'},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountSettingsNotifierProvider(account)
              .overrideWithValue(const AccountSettings()),
          generalSettingsNotifierProvider.overrideWithValue(
            const GeneralSettings(),
          ),
          misskeyProvider(account).overrideWithValue(
            Misskey(serverUrl: Uri.https(account.host), dio: dio),
          ),
          serverUrlNotifierProvider(account.host)
              .overrideWithValue(Uri.https(account.host)),
          noteNotifierProvider(
            account,
            'test',
          ).overrideWithBuild((_, _) => note),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                  body: Builder(
                    builder: (context) => FilledButton(
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        builder: (context) => const EmojiSheet(
                          account: account,
                          emoji: reaction,
                          targetNoteId: 'test',
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.misskey.doReaction));
    await tester.pumpAndSettle();
    expect(find.text(t.misskey.changeReactionConfirm), findsNothing);
    expect(find.text(t.aria.reactionConfirm), findsOne);
    await tester.tap(find.text(t.misskey.ok));
    await tester.pumpAndSettle();

    expect(
      tester
          .container()
          .read(noteNotifierProvider(account, 'test'))
          ?.myReactions,
      ['❤', reaction],
    );
  });
}
