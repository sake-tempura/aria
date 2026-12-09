import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../util/listenbrainz.dart';
import 'dio_provider.dart';

part 'listenbrainz_profile_provider.g.dart';

@riverpod
Future<ListenBrainzProfileTrack?> listenBrainzProfile(
  Ref ref,
  String username,
) async {
  final dio = ref.watch(dioProvider);
  const headers = {HttpHeaders.contentTypeHeader: 'application/json'};
  final playingNowResponse = await dio.getUri<Map<String, dynamic>>(
    listenBrainzPlayingNowUri(username),
    options: Options(headers: headers),
  );
  final playingNow = normalizeListenBrainzPlayingNowResponse(
    playingNowResponse.data,
  );
  if (playingNow == null) return null;

  try {
    final lookupResponse = await dio.getUri<Map<String, dynamic>>(
      listenBrainzMetadataLookupUri(
        title: playingNow.title,
        artist: playingNow.artist,
      ),
      options: Options(headers: headers, validateStatus: (_) => true),
    );
    return normalizeListenBrainzMetadataLookupResponse(lookupResponse.data) ??
        fallbackListenBrainzProfileTrack(playingNow);
  } on DioException {
    return null;
  }
}
