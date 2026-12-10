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
  test('normalizes additional playing-now metadata for note formatting', () {
    final result = normalizeListenBrainzPlayingNowResponse({
      'payload': {
        'listens': [
          {
            'playing_now': true,
            'track_metadata': {
              'track_name': 'Song',
              'artist_name': 'Artist',
              'release_name': 'Album',
              'additional_info': {
                'duration': 123,
                'duration_ms': 123000,
                'media_player': 'Player',
                'music_service_name': 'Service',
                'music_service': 'service',
                'submission_client': 'Client',
                'submission_client_version': '1.0',
                'recording_mbid': 'recording-id',
                'release_mbid': 'release-id',
                'tracknumber': 7,
                'isrc': 'isrc-id',
                'spotify_id': 'spotify-id',
                'tags': ['rock', 'live'],
              },
            },
          },
        ],
      },
    });

    expect(result!.releaseName, 'Album');
    expect(result.durationSec, 123);
    expect(result.trackNumber, '7');
    expect(result.tags, ['rock', 'live']);
  });

  test('formats listenbrainz note with Tempura placeholders', () {
    final track = fallbackListenBrainzProfileTrack(
      const ListenBrainzPlayingNow(
        playingNow: true,
        title: 'Song',
        artist: 'Artist',
        releaseName: 'Album',
        durationSec: 123,
        durationMs: 123000,
        recordingMbid: 'recording-id',
        releaseMbid: 'release-id',
        trackNumber: '7',
        isrc: 'isrc-id',
        spotifyId: 'spotify-id',
        tags: ['rock', 'live'],
      ),
    );

    expect(
      formatListenBrainzNote(
        format: '{artist_name}/{track_name}/{release_name}/{duration}/{duration_formatted}/{duration_ms}/{recording_mbid}/{release_mbid}/{tracknumber}/{isrc}/{spotify_id}/{tags}/{unknown}',
        track: track,
      ),
      'Artist/Song/Album/123/2:03/123000/recording-id/release-id/7/isrc-id/spotify-id/rock, live/{unknown}',
    );
  });
  test('metadata lookup keeps playing-now values used by post format', () {
    const playingNow = ListenBrainzPlayingNow(
      playingNow: true,
      title: 'Raw Song',
      artist: 'Raw Artist',
      releaseName: 'Raw Album',
      mediaPlayer: 'Player',
      recordingMbid: 'submitted-recording-id',
      releaseMbid: 'submitted-release-id',
    );

    final result = normalizeListenBrainzMetadataLookupResponse({
      'recording_name': 'Canonical Song',
      'artist_credit_name': 'Canonical Artist',
    }, playingNow: playingNow);

    expect(result!.title, 'Raw Song');
    expect(result.artist, 'Raw Artist');
    expect(result.releaseName, 'Raw Album');
    expect(result.mediaPlayer, 'Player');
    expect(
      formatListenBrainzNote(
        format: '{recording_mbid}/{release_mbid}',
        track: result,
      ),
      'submitted-recording-id/submitted-release-id',
    );
  });
}
