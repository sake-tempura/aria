import 'package:aria/model/account.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/view/dialog/avatar_decoration_search_dialog.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/dummy_me_detailed.dart';

const account = Account(host: 'misskey.tld', username: 'testuser');

class CaptureInterceptor({final bool manyInitialResults = false})
    extends Interceptor {
  final requests = <Map<String, dynamic>>[];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final data = Map<String, dynamic>.from(options.data as Map);
    requests.add(data);
    final query = data['query']! as String;
    final offset = data['offset']! as int;
    handler.resolve(
      Response(
        requestOptions: options,
        data: [
          if (query.isEmpty && offset == 0 && manyInitialResults)
            for (var i = 0; i < 50; i++)
              {
                'id': 'deco$i',
                'name': 'initial decoration $i',
                'description': 'initial description',
                'url': 'https://example.com/deco.png',
                'roleIdsThatCanBeUsedThisDecoration': <String>[],
                'category': 'Cats',
              }
          else if (query.isEmpty && offset == 50)
            {
              'id': 'deco51',
              'name': 'second page decoration',
              'description': 'second page description',
              'url': 'https://example.com/deco2.png',
              'roleIdsThatCanBeUsedThisDecoration': <String>[],
              'category': 'Dogs',
            }
          else if (query.isEmpty)
            {
              'id': 'deco1',
              'name': 'initial decoration',
              'description': 'initial description',
              'url': 'https://example.com/deco.png',
              'roleIdsThatCanBeUsedThisDecoration': <String>[],
              'category': 'Cats',
              'host': 'remote.example',
              'isRemote': true,
            }
          else
            {
              'id': 'deco2',
              'name': 'searched decoration',
              'description': 'searched description',
              'url': 'https://example.com/deco2.png',
              'roleIdsThatCanBeUsedThisDecoration': <String>[],
              'category': 'Cats',
            },
        ],
      ),
    );
  }
}

void main() {
  testWidgets('searches avatar decorations with origin and debounced query', (
    tester,
  ) async {
    final interceptor = CaptureInterceptor();
    final dio = Dio()..interceptors.add(interceptor);
    final me = dummyMeDetailed.copyWith(
      policies: const UserPolicies(canUseRemoteIconDecorations: true),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          iNotifierProvider(account).overrideWithBuild((_, _) => me),
          misskeyProvider(account).overrideWithValue(
            Misskey(serverUrl: Uri.https(account.host), dio: dio),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: AvatarDecorationSearchDialog(account: account)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(interceptor.requests, hasLength(1));
    expect(interceptor.requests.single['query'], '');
    expect(interceptor.requests.single['origin'], 'combined');
    expect(interceptor.requests.single['limit'], 50);
    expect(interceptor.requests.single['offset'], 0);
    expect(find.text('Cats'), findsOneWidget);
    expect(find.text('initial decoration'), findsOneWidget);
    expect(
      find.text('Remote: remote.example\ninitial description'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'cat');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(interceptor.requests, hasLength(2));
    expect(interceptor.requests.last['query'], 'cat');
    expect(interceptor.requests.last['origin'], 'combined');
    expect(interceptor.requests.last['offset'], 0);
    expect(find.text('searched decoration'), findsOneWidget);

    final textField = tester.widget<TextField>(find.byType(TextField));
    textField.controller?.selection = const TextSelection.collapsed(offset: 0);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('searched decoration'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(interceptor.requests, hasLength(2));
  });
  testWidgets('loads the next page with the current offset', (tester) async {
    final interceptor = CaptureInterceptor(manyInitialResults: true);
    final dio = Dio()..interceptors.add(interceptor);
    final me = dummyMeDetailed.copyWith(
      policies: const UserPolicies(canUseRemoteIconDecorations: true),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          iNotifierProvider(account).overrideWithBuild((_, _) => me),
          misskeyProvider(account).overrideWithValue(
            Misskey(serverUrl: Uri.https(account.host), dio: dio),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: AvatarDecorationSearchDialog(account: account)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Load more'),
      100.0,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(interceptor.requests, hasLength(2));
    expect(interceptor.requests.last['query'], '');
    expect(interceptor.requests.last['offset'], 50);
    expect(find.text('Dogs'), findsOneWidget);
    expect(find.text('second page decoration'), findsOneWidget);
  });
}
