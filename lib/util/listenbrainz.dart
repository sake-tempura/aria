const listenBrainzFallbackImageUrl =
    'https://coverartarchive.org/img/big_logo.svg';

class const ListenBrainzPlayingNow({
  required final bool playingNow,
  required final String title,
  required final String artist,
  final Uri? originUrl,
  final String? recordingMbid,
  final String? releaseMbid,
});

class const ListenBrainzProfileTrack({
  required final String title,
  required final String artist,
  required final Uri imageUrl,
  final Uri? musicbrainzUrl,
  final Uri? listenbrainzUrl,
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
  final additionalInfo = metadata['additional_info'];

  return ListenBrainzPlayingNow(
    playingNow: listen['playing_now'] == true,
    title: _stringValue(metadata['track_name']) ?? '',
    artist: _stringValue(metadata['artist_name']) ?? '',
    originUrl: additionalInfo is Map
        ? safeListenBrainzHttpUrl(additionalInfo['origin_url'])
        : null,
    recordingMbid: additionalInfo is Map
        ? _stringValue(additionalInfo['recording_mbid'])
        : null,
    releaseMbid: additionalInfo is Map
        ? _stringValue(additionalInfo['release_mbid'])
        : null,
  );
}

ListenBrainzProfileTrack? normalizeListenBrainzMetadataLookupResponse(
  Object? data,
) {
  if (data is! Map) return null;
  final title = _stringValue(data['recording_name']);
  if (title == null) return null;
  final additionalInfo = data['additional_info'];
  final fallbackUrl = additionalInfo is Map
      ? safeListenBrainzHttpUrl(additionalInfo['origin_url'])
      : null;
  final recordingMbid = _stringValue(data['recording_mbid']);
  final releaseMbid = _stringValue(data['release_mbid']);

  return ListenBrainzProfileTrack(
    title: title,
    artist: data['artist_credit_name'] is String
        ? data['artist_credit_name'] as String
        : '',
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
  );
}
