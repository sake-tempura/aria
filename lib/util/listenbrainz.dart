const listenBrainzFallbackImageUrl =
    'https://coverartarchive.org/img/big_logo.svg';
const defaultListenBrainzNoteFormat =
    'Now Playing: {artist_name} - {track_name} #nowplaying';

class const ListenBrainzPlayingNow({
  required final bool playingNow,
  required final String title,
  required final String artist,
  final String releaseName = '',
  final Uri? originUrl,
  final String mediaPlayer = '',
  final String musicServiceName = '',
  final String musicService = '',
  final String client = '',
  final String clientVersion = '',
  final int? durationSec,
  final int? durationMs,
  final String? recordingMbid,
  final String? releaseMbid,
  final String trackNumber = '',
  final String isrc = '',
  final String spotifyId = '',
  final List<String> tags = const [],
});

class const ListenBrainzProfileTrack({
  required final String title,
  required final String artist,
  required final Uri imageUrl,
  final Uri? musicbrainzUrl,
  final Uri? listenbrainzUrl,
  final String releaseName = '',
  final Uri? originUrl,
  final String mediaPlayer = '',
  final String musicServiceName = '',
  final String musicService = '',
  final String client = '',
  final String clientVersion = '',
  final int? durationSec,
  final int? durationMs,
  final String? recordingMbid,
  final String? releaseMbid,
  final String? playingNowRecordingMbid,
  final String? playingNowReleaseMbid,
  final String trackNumber = '',
  final String isrc = '',
  final String spotifyId = '',
  final List<String> tags = const [],
});

Uri listenBrainzPlayingNowUri(String username) {
  return Uri(
    scheme: 'https',
    host: 'api.listenbrainz.org',
    pathSegments: ['1', 'user', username, 'playing-now'],
  );
}

Uri listenBrainzMetadataLookupUri({
  required String title,
  required String artist,
}) {
  return Uri.https('api.listenbrainz.org', '/1/metadata/lookup/', {
    'artist_name': artist,
    'recording_name': title,
  });
}

Uri? safeListenBrainzHttpUrl(Object? value) {
  if (value is! String || value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }
  return uri;
}

String? _stringValue(Object? value) {
  return value is String && value.isNotEmpty ? value : null;
}

String _scalarString(Object? value) {
  return switch (value) {
    final String value => value,
    final num value => value.toString(),
    _ => '',
  };
}

int? _intValue(Object? value) {
  return switch (value) {
    final int value => value,
    final num value => value.toInt(),
    final String value => int.tryParse(value),
    _ => null,
  };
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  final result = <String>[];
  for (final item in value) {
    final string = _stringValue(item);
    if (string != null) result.add(string);
  }
  return result;
}

Map<dynamic, dynamic>? _mapValue(Object? value) {
  return value is Map ? value : null;
}

ListenBrainzPlayingNow? normalizeListenBrainzPlayingNowResponse(Object? data) {
  if (data is! Map) return null;
  final payload = data['payload'];
  if (payload is! Map) return null;
  final listens = payload['listens'];
  if (listens is! List || listens.isEmpty) return null;
  final listen = listens.first;
  if (listen is! Map) return null;
  final metadata = listen['track_metadata'];
  if (metadata is! Map) return null;
  final additionalInfo = _mapValue(metadata['additional_info']);

  return ListenBrainzPlayingNow(
    playingNow: listen['playing_now'] == true,
    title: _stringValue(metadata['track_name']) ?? '',
    artist: _stringValue(metadata['artist_name']) ?? '',
    releaseName: _stringValue(metadata['release_name']) ?? '',
    originUrl: safeListenBrainzHttpUrl(additionalInfo?['origin_url']),
    mediaPlayer: _scalarString(additionalInfo?['media_player']),
    musicServiceName: _scalarString(additionalInfo?['music_service_name']),
    musicService: _scalarString(additionalInfo?['music_service']),
    client: _scalarString(additionalInfo?['submission_client']),
    clientVersion: _scalarString(additionalInfo?['submission_client_version']),
    durationSec: _intValue(additionalInfo?['duration']),
    durationMs: _intValue(additionalInfo?['duration_ms']),
    recordingMbid: _stringValue(additionalInfo?['recording_mbid']),
    releaseMbid: _stringValue(additionalInfo?['release_mbid']),
    trackNumber: _scalarString(additionalInfo?['tracknumber']),
    isrc: _scalarString(additionalInfo?['isrc']),
    spotifyId: _scalarString(additionalInfo?['spotify_id']),
    tags: _stringList(additionalInfo?['tags']),
  );
}

ListenBrainzProfileTrack? normalizeListenBrainzMetadataLookupResponse(
  Object? data, {
  ListenBrainzPlayingNow? playingNow,
}) {
  if (data is! Map) return null;
  final title = _stringValue(data['recording_name']);
  if (title == null) return null;
  final additionalInfo = _mapValue(data['additional_info']);
  final fallbackUrl = safeListenBrainzHttpUrl(additionalInfo?['origin_url']);
  final recordingMbid = _stringValue(data['recording_mbid']);
  final releaseMbid = _stringValue(data['release_mbid']);
  final lookupArtist = data['artist_credit_name'] is String
      ? data['artist_credit_name'] as String
      : '';

  return ListenBrainzProfileTrack(
    title: playingNow != null && playingNow.title.isNotEmpty
        ? playingNow.title
        : title,
    artist: playingNow != null && playingNow.artist.isNotEmpty
        ? playingNow.artist
        : lookupArtist,
    imageUrl: releaseMbid != null
        ? Uri.https('coverartarchive.org', '/release/$releaseMbid/front-250')
        : Uri.parse(listenBrainzFallbackImageUrl),
    musicbrainzUrl: recordingMbid != null
        ? Uri.https('musicbrainz.org', '/recording/$recordingMbid')
        : fallbackUrl,
    listenbrainzUrl: recordingMbid != null
        ? Uri.https('listenbrainz.org', '/player', {
            'recording_mbids': recordingMbid,
          })
        : fallbackUrl,
    releaseName: playingNow?.releaseName ?? '',
    originUrl: playingNow?.originUrl ?? fallbackUrl,
    mediaPlayer: playingNow?.mediaPlayer ?? '',
    musicServiceName: playingNow?.musicServiceName ?? '',
    musicService: playingNow?.musicService ?? '',
    client: playingNow?.client ?? '',
    clientVersion: playingNow?.clientVersion ?? '',
    durationSec: playingNow?.durationSec,
    durationMs: playingNow?.durationMs,
    recordingMbid: recordingMbid ?? playingNow?.recordingMbid,
    releaseMbid: releaseMbid ?? playingNow?.releaseMbid,
    playingNowRecordingMbid: playingNow?.recordingMbid,
    playingNowReleaseMbid: playingNow?.releaseMbid,
    trackNumber: playingNow?.trackNumber ?? '',
    isrc: playingNow?.isrc ?? '',
    spotifyId: playingNow?.spotifyId ?? '',
    tags: playingNow?.tags ?? const [],
  );
}

ListenBrainzProfileTrack fallbackListenBrainzProfileTrack(
  ListenBrainzPlayingNow playingNow,
) {
  final recordingMbid = playingNow.recordingMbid;
  final releaseMbid = playingNow.releaseMbid;
  return ListenBrainzProfileTrack(
    title: playingNow.title,
    artist: playingNow.artist,
    imageUrl: releaseMbid != null
        ? Uri.https('coverartarchive.org', '/release/$releaseMbid/front-250')
        : Uri.parse(listenBrainzFallbackImageUrl),
    musicbrainzUrl: recordingMbid != null
        ? Uri.https('musicbrainz.org', '/recording/$recordingMbid')
        : playingNow.originUrl,
    listenbrainzUrl: recordingMbid != null
        ? Uri.https('listenbrainz.org', '/player', {
            'recording_mbids': recordingMbid,
          })
        : playingNow.originUrl,
    releaseName: playingNow.releaseName,
    originUrl: playingNow.originUrl,
    mediaPlayer: playingNow.mediaPlayer,
    musicServiceName: playingNow.musicServiceName,
    musicService: playingNow.musicService,
    client: playingNow.client,
    clientVersion: playingNow.clientVersion,
    durationSec: playingNow.durationSec,
    durationMs: playingNow.durationMs,
    recordingMbid: recordingMbid,
    releaseMbid: releaseMbid,
    playingNowRecordingMbid: playingNow.recordingMbid,
    playingNowReleaseMbid: playingNow.releaseMbid,
    trackNumber: playingNow.trackNumber,
    isrc: playingNow.isrc,
    spotifyId: playingNow.spotifyId,
    tags: playingNow.tags,
  );
}

String formatListenBrainzNote({
  required String format,
  required ListenBrainzProfileTrack track,
}) {
  final durationSec = track.durationSec;
  final durationFormatted = durationSec == null
      ? ''
      : '${durationSec ~/ 60}:${(durationSec % 60).toString().padLeft(2, '0')}';
  final replacements = {
    '{artist_name}': track.artist,
    '{track_name}': track.title,
    '{release_name}': track.releaseName,
    '{media_player}': track.mediaPlayer,
    '{music_service_name}': track.musicServiceName,
    '{music_service}': track.musicService,
    '{url}': track.originUrl?.toString() ?? '',
    '{client}': track.client,
    '{client_version}': track.clientVersion,
    '{duration}': durationSec?.toString() ?? '',
    '{duration_formatted}': durationFormatted,
    '{duration_ms}': track.durationMs?.toString() ?? '',
    '{recording_mbid}':
        track.playingNowRecordingMbid ?? track.recordingMbid ?? '',
    '{release_mbid}': track.playingNowReleaseMbid ?? track.releaseMbid ?? '',
    '{tracknumber}': track.trackNumber,
    '{isrc}': track.isrc,
    '{spotify_id}': track.spotifyId,
    '{tags}': track.tags.join(', '),
  };
  return format.replaceAllMapped(
    RegExp(r'\{[^}]+\}'),
    (match) => replacements[match[0]] ?? match[0]!,
  );
}
