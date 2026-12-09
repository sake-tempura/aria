import 'dart:async';

import 'package:aria/model/account.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/api/user_followers_notifier_provider.dart';
import 'package:aria/provider/api/user_following_notifier_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');

  ProviderContainer createContainer(Dio dio) {
    return ProviderContainer.test(
      overrides: [
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
  }

  Map<String, Object?> followingJson(String id) {
    return {
      'id': id,
      'createdAt': '2025-01-01T00:00:00.000Z',
      'followeeId': 'followee-$id',
      'followerId': 'follower-$id',
    };
  }

  test('following treats untilId as an opaque cursor', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    final firstIds = List.generate(9, (index) => 'initial-$index')
      ..add('0000opaque');
    dioAdapter.onPost(
      'users/following',
      (server) => server.reply(200, firstIds.map(followingJson).toList()),
      data: {'userId': 'user'},
    );
    dioAdapter.onPost(
      'users/following',
      (server) => server.reply(
        200,
        ['0000opaque', 'ffffopaque'].map(followingJson).toList(),
      ),
      data: {'userId': 'user', 'untilId': '0000opaque'},
    );
    dioAdapter.onPost(
      'users/following',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'userId': 'user', 'untilId': 'ffffopaque'},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);
    final provider = userFollowingNotifierProvider(account, 'user');
    final completed = Completer<void>();
    final subscription = container.listen(provider, (_, next) {
      if ((next.value?.isLastLoaded ?? false) && !completed.isCompleted) {
        completed.complete();
      }
    });
    addTearDown(subscription.close);

    await container.read(provider.future);
    await container.read(provider.notifier).loadMore();
    await completed.future;
    final state = container.read(provider).value!;

    expect(state.items.map((following) => following.id), [
      ...firstIds,
      'ffffopaque',
    ]);
    expect(state.isLastLoaded, isTrue);
  });

  test('followers treats untilId as an opaque cursor', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    final firstIds = List.generate(9, (index) => 'initial-$index')
      ..add('0000opaque');
    dioAdapter.onPost(
      'users/followers',
      (server) => server.reply(200, firstIds.map(followingJson).toList()),
      data: {'userId': 'user'},
    );
    dioAdapter.onPost(
      'users/followers',
      (server) => server.reply(
        200,
        ['0000opaque', 'ffffopaque'].map(followingJson).toList(),
      ),
      data: {'userId': 'user', 'untilId': '0000opaque'},
    );
    dioAdapter.onPost(
      'users/followers',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'userId': 'user', 'untilId': 'ffffopaque'},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);
    final provider = userFollowersNotifierProvider(account, 'user');
    final completed = Completer<void>();
    final subscription = container.listen(provider, (_, next) {
      if ((next.value?.isLastLoaded ?? false) && !completed.isCompleted) {
        completed.complete();
      }
    });
    addTearDown(subscription.close);

    await container.read(provider.future);
    await container.read(provider.notifier).loadMore();
    await completed.future;
    final state = container.read(provider).value!;

    expect(state.items.map((follower) => follower.id), [
      ...firstIds,
      'ffffopaque',
    ]);
    expect(state.isLastLoaded, isTrue);
  });
}
