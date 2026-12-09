import 'package:aria/util/listenbrainz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes playing-now response', () {
    final result = normalizeListenBrainzPlayingNowResponse({
      'payload': {
        'listens': [
          {
            'playing_now': true,
            'track_metadata': {
              'track_name': 'Song',
              'artist_name': 'Artist',
              'additional_info': {'origin_url': 'https://example.com/track'},
            },
          },
        ],
      },
    });

    expect(result, isNotNull);
    expect(result!.playingNow, isTrue);
    expect(result.title, 'Song');
    expect(result.artist, 'Artist');
    expect(result.originUrl, Uri.parse('https://example.com/track'));
    expect(result.recordingMbid, isNull);
    expect(result.releaseMbid, isNull);
  });

  test('rejects malformed playing-now response and unsafe origin urls', () {
    expect(normalizeListenBrainzPlayingNowResponse({}), isNull);
    expect(
      normalizeListenBrainzPlayingNowResponse({
        'payload': {
          'listens': [
            {
              'track_metadata': {
                'additional_info': {'origin_url': 'javascript:alert(1)'},
              },
            },
          ],
        },
      })!.originUrl,
      isNull,
    );
  });

  test('normalizes metadata lookup response with cover art and urls', () {
    final result = normalizeListenBrainzMetadataLookupResponse({
      'recording_name': 'Song',
      'artist_credit_name': 'Artist',
      'recording_mbid': 'recording-id',
      'release_mbid': 'release-id',
    });

    expect(result, isNotNull);
    expect(result!.title, 'Song');
    expect(result.artist, 'Artist');
    expect(
      result.imageUrl,
      Uri.parse('https://coverartarchive.org/release/release-id/front-250'),
    );
    expect(
      result.musicbrainzUrl,
      Uri.parse('https://musicbrainz.org/recording/recording-id'),
    );
    expect(
      result.listenbrainzUrl,
      Uri.parse('https://listenbrainz.org/player?recording_mbids=recording-id'),
    );
  });

  test('uses origin url fallback for lookup urls', () {
    final result = normalizeListenBrainzMetadataLookupResponse({
      'recording_name': 'Song',
      'additional_info': {'origin_url': 'https://example.com/origin'},
    });

    expect(result!.imageUrl, Uri.parse(listenBrainzFallbackImageUrl));
    expect(result.musicbrainzUrl, Uri.parse('https://example.com/origin'));
    expect(result.listenbrainzUrl, Uri.parse('https://example.com/origin'));
  });
  test('fallback uses playing-now mbids for cover art and links', () {
    final result = fallbackListenBrainzProfileTrack(
      const ListenBrainzPlayingNow(
        playingNow: true,
        title: 'Song',
        artist: 'Artist',
        recordingMbid: 'recording-id',
        releaseMbid: 'release-id',
      ),
    );

    expect(
      result.imageUrl,
      Uri.parse('https://coverartarchive.org/release/release-id/front-250'),
    );
    expect(
      result.musicbrainzUrl,
      Uri.parse('https://musicbrainz.org/recording/recording-id'),
    );
    expect(
      result.listenbrainzUrl,
      Uri.parse('https://listenbrainz.org/player?recording_mbids=recording-id'),
    );
  });
}
