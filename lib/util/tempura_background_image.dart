import 'dart:math';

final _random = Random();

String? tempuraBackgroundImageUrl(Map<String, dynamic>? meta) {
  if (meta == null) return null;
  final urls = switch (meta['backgroundImageUrls']) {
    final List<dynamic> urls =>
      urls
          .map(
            (entry) => switch (entry) {
              {'url': final String url} when url.isNotEmpty => url,
              final String url when url.isNotEmpty => url,
              _ => null,
            },
          )
          .whereType<String>()
          .toList(),
    _ => const <String>[],
  };
  if (urls.isNotEmpty) {
    return urls[_random.nextInt(urls.length)];
  }
  if (meta['backgroundImageUrl'] case final String url when url.isNotEmpty) {
    return url;
  }
  return null;
}
