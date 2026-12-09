import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/note_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/view/widget/note_detail_tab_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/dummy_me_detailed.dart';
import '../../test_util/dummy_note.dart';
import '../../test_util/dummy_user_lite.dart';
import '../../test_util/fake_shared_preferences.dart';

Future<void> setupWidget(
  WidgetTester tester, {
  required Dio dio,
  List<String> endpoints = const ['notes/quotes'],
  Note? note,
  GeneralSettings generalSettings = const GeneralSettings(),
}) async {
  const account = Account(host: 'misskey.tld');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        endpointsNotifierProvider(account.host)
            .overrideWithBuild((_, _) => endpoints),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
        generalSettingsNotifierProvider.overrideWithValue(generalSettings),
        iNotifierProvider(
          account,
        ).overrideWithBuild((_, _) => dummyMeDetailed.copyWith(id: 'testuser')),
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
        if (note != null)
          noteNotifierProvider(account, 'note').overrideWithValue(note),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: NoteDetailTabView(
            account: account,
            noteId: 'note',
            showSubNoteFooter: false,
            verticalPadding: 8.0,
            horizontalPadding: 8.0,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('should lazily load renotes and quotes when selected', (
    tester,
  ) async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    var childrenRequests = 0;
    var renotesRequests = 0;
    var quotesRequests = 0;
    dioAdapter.onPost(
      'notes/children',
      (server) => server.replyCallback(200, (_) {
        childrenRequests++;
        return <Map<String, Object?>>[];
      }),
      data: {'noteId': 'note', 'depth': 1},
    );
    dioAdapter.onPost(
      'notes/renotes',
      (server) => server.replyCallback(200, (_) {
        renotesRequests++;
        return <Map<String, Object?>>[];
      }),
      data: {'noteId': 'note', 'limit': 20},
    );
    dioAdapter.onPost(
      'notes/quotes',
      (server) => server.replyCallback(200, (_) {
        quotesRequests++;
        return <Map<String, Object?>>[];
      }),
      data: {'noteId': 'note', 'limit': 30},
    );

    await setupWidget(tester, dio: dio);

    expect(childrenRequests, 1);
    expect(renotesRequests, 0);
    expect(quotesRequests, 0);
    expect(find.byIcon(Icons.format_quote), findsOneWidget);

    await tester.tap(find.byIcon(Icons.format_quote));
    await tester.pumpAndSettle();
    expect(quotesRequests, 1);
    expect(renotesRequests, 0);

    await tester.tap(find.byIcon(Icons.repeat));
    await tester.pumpAndSettle();
    expect(renotesRequests, 1);

    await tester.tap(find.byIcon(Icons.format_quote));
    await tester.pumpAndSettle();
    expect(quotesRequests, 1);

    await tester.tap(find.byIcon(Icons.reply));
    await tester.pumpAndSettle();
    expect(childrenRequests, 1);
  });

  testWidgets('should lazily load reaction users after selecting a reaction', (
    tester,
  ) async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    var reactionsRequests = 0;
    dioAdapter.onPost(
      'notes/children',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'noteId': 'note', 'depth': 1},
    );
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.replyCallback(200, (_) {
        reactionsRequests++;
        return [
          {
            'id': 'reaction',
            'createdAt': DateTime(2024).toIso8601String(),
            'user': dummyUserLite
                .copyWith(id: 'reactor', username: 'reactor')
                .toJson(),
            'type': '👍',
          },
        ];
      }),
      data: {'noteId': 'note', 'type': '👍', 'limit': 20},
    );

    await setupWidget(
      tester,
      dio: dio,
      note: dummyNote.copyWith(id: 'note', reactions: {'👍': 2}),
    );

    expect(find.byIcon(Icons.emoji_emotions_outlined), findsOneWidget);
    expect(reactionsRequests, 0);

    await tester.tap(find.byIcon(Icons.emoji_emotions_outlined));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(reactionsRequests, 0);

    await tester.tap(find.text('👍'));
    await tester.pumpAndSettle();
    expect(reactionsRequests, greaterThan(0));
    expect(find.text('reactor'), findsOneWidget);
  });

  testWidgets('should not load reaction users when reaction users are hidden', (
    tester,
  ) async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    var reactionsRequests = 0;
    dioAdapter.onPost(
      'notes/children',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'noteId': 'note', 'depth': 1},
    );
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.replyCallback(200, (_) {
        reactionsRequests++;
        return <Map<String, Object?>>[];
      }),
      data: {'noteId': 'note', 'type': '👍', 'limit': 20},
    );

    await setupWidget(
      tester,
      dio: dio,
      note: dummyNote.copyWith(id: 'note', reactions: {'👍': 2}),
      generalSettings: const GeneralSettings(hideReactionUsers: true),
    );

    await tester.tap(find.byIcon(Icons.emoji_emotions_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('👍'));
    await tester.pumpAndSettle();

    expect(reactionsRequests, 0);
  });

  testWidgets(
    'should hide the quotes tab when the server does not support it',
    (tester) async {
      final dio = Dio();
      final dioAdapter = DioAdapter(dio: dio);
      dioAdapter.onPost(
        'notes/children',
        (server) => server.reply(200, <Map<String, Object?>>[]),
        data: {'noteId': 'note', 'depth': 1},
      );

      await setupWidget(tester, dio: dio, endpoints: const []);

      expect(find.byIcon(Icons.format_quote), findsNothing);
      expect(find.byIcon(Icons.repeat), findsOneWidget);
    },
  );
}
