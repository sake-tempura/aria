import 'package:aria/provider/dio_provider.dart';
import 'package:aria/provider/listenbrainz_profile_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/util/listenbrainz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../test_util/fake_shared_preferences.dart';

void main() {
  test('fetches playing-now and metadata lookup', () async {
    final dio = Dio();
    final adapter = DioAdapter(dio: dio);
    adapter.onGet(
      listenBrainzPlayingNowUri('user').toString(),
      (server) => server.reply(200, {
        'payload': {
          'listens': [
            {
              'playing_now': true,
              'track_metadata': {'track_name': 'Song', 'artist_name': 'Artist'},
            },
          ],
        },
      }),
    );
    adapter.onGet(
      listenBrainzMetadataLookupUri(title: 'Song', artist: 'Artist').toString(),
      (server) => server.reply(200, {
        'recording_name': 'Song',
        'artist_credit_name': 'Artist',
        'recording_mbid': 'recording-id',
        'release_mbid': 'release-id',
      }),
    );
    final container = ProviderContainer.test(
      overrides: [
        dioProvider.overrideWithValue(dio),
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
      ],
    );
    addTearDown(container.dispose);

    final track = await container.read(
      listenBrainzProfileProvider('user').future,
    );

    expect(track, isNotNull);
    expect(track!.title, 'Song');
    expect(track.artist, 'Artist');
    expect(
      track.imageUrl,
      Uri.parse('https://coverartarchive.org/release/release-id/front-250'),
    );
  });

  test('falls back to playing-now metadata when lookup has no match', () async {
    final dio = Dio();
    final adapter = DioAdapter(dio: dio);
    adapter.onGet(
      listenBrainzPlayingNowUri('user').toString(),
      (server) => server.reply(200, {
        'payload': {
          'listens': [
            {
              'playing_now': true,
              'track_metadata': {
                'track_name': 'Song',
                'artist_name': 'Artist',
                'additional_info': {
                  'origin_url': 'https://example.com/track',
                  'recording_mbid': 'recording-id',
                  'release_mbid': 'release-id',
                },
              },
            },
          ],
        },
      }),
    );
    adapter.onGet(
      listenBrainzMetadataLookupUri(title: 'Song', artist: 'Artist').toString(),
      (server) => server.reply(404, {'error': 'not found'}),
    );
    final container = ProviderContainer.test(
      overrides: [
        dioProvider.overrideWithValue(dio),
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
      ],
    );
    addTearDown(container.dispose);

    final track = await container.read(
      listenBrainzProfileProvider('user').future,
    );

    expect(track, isNotNull);
    expect(
      track!.imageUrl,
      Uri.parse('https://coverartarchive.org/release/release-id/front-250'),
    );
    expect(
      track.musicbrainzUrl,
      Uri.parse('https://musicbrainz.org/recording/recording-id'),
    );
    expect(
      track.listenbrainzUrl,
      Uri.parse('https://listenbrainz.org/player?recording_mbids=recording-id'),
    );
  });

  test('hides profile when there is no listen', () async {
    final dio = Dio();
    final adapter = DioAdapter(dio: dio);
    adapter.onGet(
      listenBrainzPlayingNowUri('user').toString(),
      (server) => server.reply(200, {
        'payload': {'listens': <Object?>[]},
      }),
    );
    final container = ProviderContainer.test(
      overrides: [
        dioProvider.overrideWithValue(dio),
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
      ],
    );
    addTearDown(container.dispose);

    final track = await container.read(
      listenBrainzProfileProvider('user').future,
    );

    expect(track, isNull);
  });
}
