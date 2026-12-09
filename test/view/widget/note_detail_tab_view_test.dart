import 'package:aria/model/account.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/view/widget/note_detail_tab_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

Future<void> setupWidget(
  WidgetTester tester, {
  required Dio dio,
  List<String> endpoints = const ['notes/quotes'],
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
