import 'dart:async';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/fx_twitter.dart';
import '../util/fx_twitter.dart';
import 'dio_provider.dart';

part 'fx_twitter_provider.g.dart';

class const FxTwitterException(final String message) implements Exception {
  @override
  String toString() => message;
}

@riverpod
Future<FxTweet> fxTweet(
  Ref ref,
  String provider,
  String screenName,
  String tweetId,
) async {
  final normalizedProvider = normalizeFxTwitterEmbedProvider(provider);
  if (normalizedProvider == null) {
    throw const FxTwitterException('Invalid FxTwitter provider');
  }
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(minutes: 5), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  try {
    final response = await ref
        .read(dioProvider)
        .getUri<Map<String, dynamic>>(
          Uri(
            scheme: 'https',
            host: 'api.$normalizedProvider',
            pathSegments: [screenName, 'status', tweetId],
          ),
        );
    final data = response.data;
    if (data == null) {
      throw const FxTwitterException('Empty FxTwitter response');
    }
    final code = (data['code'] as num?)?.toInt();
    final tweetJson = data['tweet'];
    if (code != 200 || tweetJson is! Map<String, dynamic>) {
      throw FxTwitterException(
        data['message'] as String? ?? 'Failed to fetch tweet data',
      );
    }
    return FxTweet.fromJson(tweetJson);
  } on DioException catch (error) {
    timer?.cancel();
    link.close();
    throw FxTwitterException(error.message ?? 'Failed to fetch tweet data');
  } catch (_) {
    timer?.cancel();
    link.close();
    rethrow;
  }
}
