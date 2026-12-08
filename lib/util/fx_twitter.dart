import 'package:collection/collection.dart';
import 'package:mfm_parser/mfm_parser.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../model/fx_twitter.dart';

String? normalizeFxTwitterEmbedProvider(String? value) {
  final provider = value?.trim().toLowerCase();
  if (provider == null || provider.isEmpty) return null;
  final withoutTrailingDot = provider.endsWith('.')
      ? provider.substring(0, provider.length - 1)
      : provider;
  final valid = RegExp(
    r'^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$',
  ).hasMatch(withoutTrailingDot);
  return valid ? withoutTrailingDot : null;
}

String _escapeMfmLinkText(String text) =>
    text.replaceAll('[', '').replaceAll(']', '');

({String label, String url})? _facetLink(
  FxTweetTextFacet facet,
  String originalText,
) {
  final label = _escapeMfmLinkText(facet.display ?? facet.text ?? originalText);

  if (facet.type == 'mention') {
    final screenName =
        facet.screenName ?? originalText.replaceFirst(RegExp('^@'), '');
    return (
      label: label,
      url: 'https://twitter.com/${Uri.encodeComponent(screenName)}',
    );
  }

  if (facet.type == 'hashtag') {
    final hashtag = (facet.text ?? originalText).replaceFirst('#', '');
    return (
      label: label,
      url: 'https://twitter.com/hashtag/${Uri.encodeComponent(hashtag)}',
    );
  }

  final url = facet.replacement ?? facet.original;
  if (url != null && RegExp('^https?://').hasMatch(url)) {
    return (label: label, url: url);
  }

  return null;
}

({String screenName, String tweetId})? extractFxTweetInfo(Uri url) {
  if (url.host
      case 'twitter.com' || 'mobile.twitter.com' || 'x.com' || 'mobile.x.com') {
    final segments = url.pathSegments;
    if (segments.length >= 3 &&
        (segments[1] == 'status' || segments[1] == 'statuses') &&
        RegExp(r'^[A-Za-z0-9_]+$').hasMatch(segments[0])) {
      final id = int.tryParse(segments[2])?.toString();
      if (id != null) {
        return (screenName: segments[0], tweetId: id);
      }
    }
  }
  return null;
}

String? extractTweetId(Uri url) {
  if (url.host
      case 'twitter.com' || 'mobile.twitter.com' || 'x.com' || 'mobile.x.com') {
    final segments = url.pathSegments;
    final index = segments.indexWhere(
      (segment) => segment == 'status' || segment == 'statuses',
    );
    if (index < 0 || segments.length - 1 <= index) {
      return null;
    }
    return int.tryParse(segments[index + 1])?.toString();
  }
  return null;
}

String? processPlainFxTweetText(String? text) {
  if (text == null || text.isEmpty) return null;
  var processed = text;

  processed = processed.replaceAllMapped(
    RegExp(r'(^|[^A-Za-z0-9_])@([A-Za-z0-9_]{1,15})\b'),
    (match) {
      final mention = '@${match[2]}';
      return '${match[1]}[$mention](https://twitter.com/${match[2]})';
    },
  );

  processed = processed.replaceAllMapped(RegExp(r'(^|[^\w#])#([^\s#@]+)'), (
    match,
  ) {
    final hashtag = match[2]!;
    return '${match[1]}[#$hashtag](https://twitter.com/hashtag/${Uri.encodeComponent(hashtag)})';
  });

  return processed;
}

String _unescapeFxTweetText(String text) {
  return text
      .replaceAll('&#34;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&amp;', '&');
}

int _clampedIndex(int value, int length) => value.clamp(0, length);

int _utf16IndexFromUnicodeScalarOffset(String text, int unicodeOffset) {
  if (unicodeOffset <= 0) return 0;
  var utf16Index = 0;
  var scalarIndex = 0;
  for (final rune in text.runes) {
    if (scalarIndex >= unicodeOffset) break;
    scalarIndex++;
    utf16Index += rune > 0xffff ? 2 : 1;
  }
  return utf16Index;
}

String? processFxTweetText(FxTweet? tweet) {
  if (tweet == null) return null;
  final rawText = tweet.rawText;
  if (rawText == null || rawText.text.isEmpty) {
    return processPlainFxTweetText(tweet.text);
  }

  final length = rawText.text.length;
  final displayStart = _clampedIndex(rawText.displayStart, length);
  final displayEnd = _clampedIndex(rawText.displayEnd ?? length, length);
  if (displayStart >= displayEnd) {
    return processPlainFxTweetText(tweet.text);
  }

  var processed = rawText.text.substring(displayStart, displayEnd);
  final facets =
      rawText.facets
          .map((facet) {
            final start = tweet.isNoteTweet
                ? _utf16IndexFromUnicodeScalarOffset(rawText.text, facet.start)
                : facet.start;
            final end = tweet.isNoteTweet
                ? _utf16IndexFromUnicodeScalarOffset(rawText.text, facet.end)
                : facet.end;
            return (facet: facet, start: start, end: end);
          })
          .where(
            (item) =>
                item.start >= displayStart &&
                item.start < displayEnd &&
                item.end > item.start,
          )
          .toList()
        ..sort((a, b) => b.start.compareTo(a.start));

  for (final item in facets) {
    final facet = item.facet;
    final from = _clampedIndex(item.start - displayStart, processed.length);
    final to = _clampedIndex(item.end - displayStart, processed.length);
    if (from >= to) continue;
    if (facet.type == 'media') {
      processed = processed.substring(0, from) + processed.substring(to);
      continue;
    }

    final originalText = processed.substring(from, to);
    final link = _facetLink(facet, originalText);
    if (link == null) continue;
    processed =
        '${processed.substring(0, from)}[${link.label}](${link.url})'
        '${processed.substring(to)}';
  }

  final result = _unescapeFxTweetText(processed.trim());
  return result.isNotEmpty ? result : tweet.text;
}

({String label, String url, int end})? _parseFxTweetMarkdownLink(
  String text,
  int start,
) {
  if (start >= text.length || text[start] != '[') return null;
  final labelEnd = text.indexOf('](', start + 1);
  if (labelEnd < 0) return null;

  final urlStart = labelEnd + 2;
  if (!text.startsWith('http://', urlStart) &&
      !text.startsWith('https://', urlStart)) {
    return null;
  }

  var index = urlStart;
  var parentheses = 0;
  while (index < text.length) {
    final character = text[index];
    if (character.trim().isEmpty) return null;
    if (character == '(') {
      parentheses++;
    } else if (character == ')') {
      if (parentheses == 0) {
        final url = text.substring(urlStart, index);
        if (url.isEmpty) return null;
        return (
          label: text.substring(start + 1, labelEnd),
          url: url,
          end: index + 1,
        );
      }
      parentheses--;
    }
    index++;
  }
  return null;
}

int _fxTweetPlainUrlEnd(String text, int start) {
  var end = start;
  var parentheses = 0;
  while (end < text.length) {
    final character = text[end];
    if (character.trim().isEmpty ||
        character == '<' ||
        character == '>' ||
        character == '[') {
      break;
    }
    if (character == '(') {
      parentheses++;
    } else if (character == ')') {
      if (parentheses == 0) break;
      parentheses--;
    }
    end++;
  }

  const trailingCharacters = ".,!?;:'\"`]}";
  while (end > start && trailingCharacters.contains(text[end - 1])) {
    end--;
  }
  return end;
}

void _addFxTweetPlainNodes(List<MfmNode> nodes, String text) {
  if (text.isNotEmpty) {
    nodes.addAll(parseSimple(text));
  }
}

List<MfmNode>? fxTweetTextMfmNodes(String? text) {
  if (text == null || text.isEmpty) return null;

  final nodes = <MfmNode>[];
  var cursor = 0;
  var plainStart = 0;

  while (cursor < text.length) {
    final markdownLink = _parseFxTweetMarkdownLink(text, cursor);
    if (markdownLink != null) {
      _addFxTweetPlainNodes(nodes, text.substring(plainStart, cursor));
      nodes.add(
        MfmLink(
          silent: false,
          url: markdownLink.url,
          children: parseSimple(markdownLink.label),
        ),
      );
      cursor = markdownLink.end;
      plainStart = cursor;
      continue;
    }

    if (text.startsWith('http://', cursor) ||
        text.startsWith('https://', cursor)) {
      final end = _fxTweetPlainUrlEnd(text, cursor);
      if (end > cursor) {
        _addFxTweetPlainNodes(nodes, text.substring(plainStart, cursor));
        nodes.add(MfmUrl(url: text.substring(cursor, end)));
        cursor = end;
        plainStart = cursor;
        continue;
      }
    }

    cursor++;
  }

  _addFxTweetPlainNodes(nodes, text.substring(plainStart));
  return nodes.isEmpty ? null : nodes;
}

String? processFxCommunityNoteText(FxCommunityNote? note) {
  final text = note?.text;
  if (note == null || text == null || text.isEmpty) return null;
  var processed = text;
  final entities = [...note.entities]
    ..sort((a, b) => b.fromIndex.compareTo(a.fromIndex));

  for (final entity in entities) {
    final from = _clampedIndex(entity.fromIndex, processed.length);
    final to = _clampedIndex(entity.toIndex, processed.length);
    if (from >= to || entity.ref.url.isEmpty) continue;
    final originalText = processed.substring(from, to);
    processed =
        '${processed.substring(0, from)}'
        '[${_escapeMfmLinkText(originalText)}](${entity.ref.url})'
        '${processed.substring(to)}';
  }

  return processed;
}

String fxTweetImageMimeType(String url) {
  final pathname = url.split('?').first.toLowerCase();
  if (pathname.endsWith('.png')) return 'image/png';
  if (pathname.endsWith('.webp')) return 'image/webp';
  if (pathname.endsWith('.gif')) return 'image/gif';
  return 'image/jpeg';
}

String fxTweetVideoSource(FxTweetMedia media) {
  final variants = [...media.variants, ...media.formats].where((variant) {
    final mime =
        variant.contentType ??
        (variant.container == 'mp4' ? 'video/mp4' : null);
    return mime == 'video/mp4' &&
        variant.url.isNotEmpty &&
        (variant.codec == null ||
            variant.codec == 'h264' ||
            variant.codec == 'avc1');
  }).toList()..sort((a, b) => (b.bitrate ?? 0).compareTo(a.bitrate ?? 0));
  final best = variants.firstOrNull?.url;
  return best != null && best.isNotEmpty ? best : media.url;
}

DriveFile fxTweetMediaToDriveFile(
  FxTweetMedia media,
  FxTweet? tweet,
  int index,
  String fallbackTweetId,
) {
  final isVideo = media.isVideo;
  final name =
      media.url.split('?').first.split('/').lastOrNull ?? 'media_$index';
  final id = '${tweet?.id ?? fallbackTweetId}:${media.id ?? index}:$name';
  final createdAt = tweet?.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  return DriveFile(
    id: id,
    createdAt: createdAt,
    name: name.isEmpty ? 'media_$index' : name,
    type: isVideo ? 'video/mp4' : fxTweetImageMimeType(media.url),
    md5: '',
    size: 0,
    isSensitive: tweet?.possiblySensitive ?? false,
    properties: DriveFileProperties(width: media.width, height: media.height),
    url: isVideo ? fxTweetVideoSource(media) : media.url,
    thumbnailUrl: isVideo ? media.thumbnailUrl : media.url,
    comment: media.altText,
  );
}
