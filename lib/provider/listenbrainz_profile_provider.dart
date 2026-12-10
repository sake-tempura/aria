import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../util/listenbrainz.dart';
import 'dio_provider.dart';
import 'general_settings_notifier_provider.dart';

part 'listenbrainz_profile_provider.g.dart';

@riverpod
Future<ListenBrainzProfileTrack?> listenBrainzProfile(
  Ref ref,
  String username,
) async {
  final refreshIntervalSec = ref.watch(
    generalSettingsNotifierProvider.select(
      (settings) => settings.listenbrainzRefreshIntervalSec,
    ),
  );
  if (refreshIntervalSec > 0) {
    final timer = Timer.periodic(
      Duration(seconds: refreshIntervalSec),
      (_) => ref.invalidateSelf(),
    );
    ref.onDispose(timer.cancel);
  }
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
    return normalizeListenBrainzMetadataLookupResponse(
          lookupResponse.data,
          playingNow: playingNow,
        ) ??
        fallbackListenBrainzProfileTrack(playingNow);
  } on DioException {
    return null;
  }
}
