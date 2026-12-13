import 'package:aria/model/account.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/meta_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/tempura_capabilities_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_me_detailed.dart';

class _EndpointSchemaInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final data = Map<String, dynamic>.from(options.data as Map);
    final params = switch (data['endpoint']) {
      'notes/create' => [
        {'name': 'deliveryTargets', 'type': 'object'},
        {'name': 'scheduledDelete', 'type': 'object'},
      ],
      'i/update' => [
        {'name': 'listenbrainz', 'type': 'string'},
      ],
      _ => <Map<String, String>>[],
    };
    handler.resolve(
      Response(requestOptions: options, data: {'params': params}),
    );
  }
}

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');

  test('detects antenna timeline search and note removal support', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'endpoint',
      (server) => server.reply(200, {
        'params': [
          {'name': 'antennaId', 'type': 'string'},
          {'name': 'query', 'type': 'string'},
        ],
      }),
      data: {'endpoint': 'antennas/notes'},
    );
    final container = ProviderContainer.test(
      overrides: [
        endpointsNotifierProvider(account.host).overrideWithBuild(
          (_, _) => ['antennas/notes', 'antennas/remove-note'],
        ),
        metaNotifierProvider(account.host)
            .overrideWithBuild((_, _) => const MetaResponse()),
        iNotifierProvider(account).overrideWithBuild((_, _) => dummyMeDetailed),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
    addTearDown(container.dispose);

    final capabilities = await container.read(
      tempuraCapabilitiesProvider(account).future,
    );

    expect(capabilities.antennaTimelineSearch, isTrue);
    expect(capabilities.antennaRemoveNote, isTrue);
  });

  test('does not enable antenna search without the query parameter', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'endpoint',
      (server) => server.reply(200, {
        'params': [
          {'name': 'antennaId', 'type': 'string'},
        ],
      }),
      data: {'endpoint': 'antennas/notes'},
    );
    final container = ProviderContainer.test(
      overrides: [
        endpointsNotifierProvider(account.host)
            .overrideWithBuild((_, _) => ['antennas/notes']),
        metaNotifierProvider(account.host)
            .overrideWithBuild((_, _) => const MetaResponse()),
        iNotifierProvider(account).overrideWithBuild((_, _) => dummyMeDetailed),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
    addTearDown(container.dispose);

    final capabilities = await container.read(
      tempuraCapabilitiesProvider(account).future,
    );

    expect(capabilities.antennaTimelineSearch, isFalse);
    expect(capabilities.antennaRemoveNote, isFalse);
  });
  test(
    'enables LLM for administrators without an explicit role policy',
    () async {
      final container = ProviderContainer.test(
        overrides: [
          endpointsNotifierProvider(account.host)
              .overrideWithBuild((_, _) => ['notes/llm-gen']),
          metaNotifierProvider(account.host).overrideWithBuild(
            (_, _) => const MetaResponse(
              serverOpenAIEnabled: true,
              serverOpenAIDestinationId: 'destination',
            ),
          ),
          iNotifierProvider(account).overrideWithBuild(
            (_, _) => dummyMeDetailed.copyWith(
              isAdmin: true,
              policies: const UserPolicies(canUseGeminiLLMAPI: false),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final capabilities = await container.read(
        tempuraCapabilitiesProvider(account).future,
      );

      expect(capabilities.serverLlm, isTrue);
      expect(capabilities.relayedUserLlm, isTrue);
    },
  );

  test('detects listenbrainz profile support from i/update schema', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'endpoint',
      (server) => server.reply(200, {
        'params': [
          {'name': 'listenbrainz', 'type': 'string'},
        ],
      }),
      data: {'endpoint': 'i/update'},
    );
    final container = ProviderContainer.test(
      overrides: [
        endpointsNotifierProvider(account.host)
            .overrideWithBuild((_, _) => ['i/update']),
        metaNotifierProvider(account.host)
            .overrideWithBuild((_, _) => const MetaResponse()),
        iNotifierProvider(account).overrideWithBuild((_, _) => dummyMeDetailed),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
    addTearDown(container.dispose);

    final capabilities = await container.read(
      tempuraCapabilitiesProvider(account).future,
    );

    expect(capabilities.listenbrainzProfile, isTrue);
  });

  test('keeps endpoint schema capabilities when meta is unavailable', () async {
    final dio = Dio()..interceptors.add(_EndpointSchemaInterceptor());
    final container = ProviderContainer.test(
      overrides: [
        endpointsNotifierProvider(account.host).overrideWithBuild(
          (_, _) => ['notes/create', 'i/update', 'i/followers-servers'],
        ),
        metaNotifierProvider(account.host).overrideWithBuild((_, _) {
          throw StateError('meta decode failed');
        }),
        iNotifierProvider(account).overrideWithBuild((_, _) => dummyMeDetailed),
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
    addTearDown(container.dispose);

    final subscription = container.listen(
      tempuraCapabilitiesProvider(account),
      (_, _) {},
    );
    addTearDown(subscription.close);
    final capabilities = await container.read(
      tempuraCapabilitiesProvider(account).future,
    );

    expect(capabilities.deliveryTargets, isTrue);
    expect(capabilities.scheduledDelete, isTrue);
    expect(capabilities.listenbrainzProfile, isTrue);
    expect(capabilities.serverLlm, isFalse);
  });
}
