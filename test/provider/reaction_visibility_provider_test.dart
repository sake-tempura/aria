import 'package:aria/model/account.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/api/reaction_visibility_provider.dart';
import 'package:aria/provider/user_relations_revision_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_user_lite.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');

  ProviderContainer createContainer(
    Dio dio, {
    List<String> endpoints = const ['notes/custom-timeline'],
  }) {
    return ProviderContainer.test(
      overrides: [
        endpointsNotifierProvider(account.host)
            .overrideWithBuild((_, _) => endpoints),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
  }

  test('returns true without an API request for guests', () async {
    const guest = Account(host: 'misskey.tld');
    final dio = Dio();
    DioAdapter(dio: dio);
    final container = ProviderContainer.test(
      overrides: [
        misskeyProvider(guest).overrideWithValue(
          Misskey(serverUrl: Uri.https(guest.host), dio: dio),
        ),
      ],
    );
    addTearDown(container.dispose);

    final result = await container.read(
      reactionVisibilityProvider(guest, 'note', ':emoji:', 1).future,
    );

    expect(result, isTrue);
  });

  test('returns false when no visible reaction user remains', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'noteId': 'note', 'type': ':emoji:', 'limit': 1},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final result = await container.read(
      reactionVisibilityProvider(account, 'note', ':emoji:', 1).future,
    );

    expect(result, isFalse);
  });

  test('returns true when a visible reaction user remains', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.reply(200, [
        {
          'id': 'reaction',
          'createdAt': '2024-01-01T00:00:00.000Z',
          'type': ':emoji:',
          'user': dummyUserLite.toJson(),
        },
      ]),
      data: {'noteId': 'note', 'type': ':emoji:', 'limit': 1},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final result = await container.read(
      reactionVisibilityProvider(account, 'note', ':emoji:', 1).future,
    );

    expect(result, isTrue);
  });

  test('falls back to visible when the request fails', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.reply(500, {'error': 'test'}),
      data: {'noteId': 'note', 'type': ':emoji:', 'limit': 1},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final result = await container.read(
      reactionVisibilityProvider(account, 'note', ':emoji:', 1).future,
    );

    expect(result, isTrue);
  });

  test('requests again when user relations change', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    var requests = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests++;
          handler.next(options);
        },
      ),
    );
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'noteId': 'note', 'type': ':emoji:', 'limit': 1},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final provider = reactionVisibilityProvider(account, 'note', ':emoji:', 1);
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    expect(await container.read(provider.future), isFalse);
    expect(requests, 1);

    container
        .read(userRelationsRevisionNotifierProvider(account).notifier)
        .bump();
    expect(await container.read(provider.future), isFalse);
    expect(requests, 2);
  });
  test(
    'returns true without checking reactions on non-Tempura servers',
    () async {
      final dio = Dio();
      var requests = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests++;
            handler.next(options);
          },
        ),
      );
      DioAdapter(dio: dio);
      final container = createContainer(dio, endpoints: []);
      addTearDown(container.dispose);

      final result = await container.read(
        reactionVisibilityProvider(account, 'note', ':emoji:', 1).future,
      );

      expect(result, isTrue);
      expect(requests, 0);
    },
  );

  test('checks both modern and legacy types for legacy reactions', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    final requestedTypes = <String>[];
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (options.data case {'type': final String type}) {
            requestedTypes.add(type);
          }
          handler.next(options);
        },
      ),
    );
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'noteId': 'note', 'type': '👍', 'limit': 1},
    );
    dioAdapter.onPost(
      'notes/reactions',
      (server) => server.reply(200, [
        {
          'id': 'reaction',
          'createdAt': '2024-01-01T00:00:00.000Z',
          'type': '👍',
          'user': dummyUserLite.toJson(),
        },
      ]),
      data: {'noteId': 'note', 'type': 'like', 'limit': 1},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final result = await container.read(
      reactionVisibilityProvider(account, 'note', '👍', 1).future,
    );

    expect(result, isTrue);
    expect(requestedTypes, ['👍', 'like']);
  });
}
