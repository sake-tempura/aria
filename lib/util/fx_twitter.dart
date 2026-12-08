import 'dart:math' as math;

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

bool _isFxTweetHttpUrl(String url) {
  return RegExp('^https?://', caseSensitive: false).hasMatch(url);
}

({String label, String url})? _facetLink(
  FxTweetTextFacet facet,
  String originalText,
) {
  final label = facet.display ?? facet.text ?? originalText;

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
  if (url != null && _isFxTweetHttpUrl(url)) {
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

bool _mayBeFxTweetEmojiStart(int code) {
  return (0xD800 <= code && code <= 0xDBFF) ||
      (0x2000 <= code && code <= 0x2DFF) ||
      (0x30 <= code && code <= 0x39) ||
      code == 0x23 ||
      code == 0x2A ||
      code == 0xA9 ||
      code == 0xAE ||
      code == 0x3030 ||
      code == 0x303D ||
      code == 0x3297 ||
      code == 0x3299 ||
      code == 0xE50A ||
      code == 0xFE0F;
}

MfmUnicodeEmoji? _fxTweetUnicodeEmojiAt(String text, int index) {
  if (index >= text.length ||
      !_mayBeFxTweetEmojiStart(text.codeUnitAt(index))) {
    return null;
  }
  var end = math.min(text.length, index + 64);
  if (end < text.length &&
      text.codeUnitAt(end - 1) >= 0xD800 &&
      text.codeUnitAt(end - 1) <= 0xDBFF) {
    end++;
  }
  final first = parseSimple(text.substring(index, end)).firstOrNull;
  return first is MfmUnicodeEmoji ? first : null;
}

bool _isFxTweetWordChar(String character) {
  return RegExp(r'^[A-Za-z0-9_]$').hasMatch(character);
}

bool _isFxTweetHashtagChar(String character) {
  return RegExp(r'^[A-Za-z0-9_ぁ-んァ-ヶー一-龠々]$').hasMatch(character);
}

bool _isFxTweetWhitespace(String character) {
  return character.trim().isEmpty;
}

bool _isFxTweetHttpUrlAt(String text, int index) {
  return RegExp('https?://', caseSensitive: false).matchAsPrefix(text, index) !=
      null;
}

int _fxTweetPlainUrlEnd(String text, int start) {
  var end = start;
  var parentheses = 0;
  var brackets = 0;
  var braces = 0;
  while (end < text.length) {
    final character = text[end];
    if (_isFxTweetWhitespace(character) ||
        character == '<' ||
        character == '>') {
      break;
    }
    if ((character == ')' && parentheses == 0) ||
        (character == ']' && brackets == 0) ||
        (character == '}' && braces == 0)) {
      break;
    }
    switch (character) {
      case '(':
        parentheses++;
      case ')':
        parentheses--;
      case '[':
        brackets++;
      case ']':
        brackets--;
      case '{':
        braces++;
      case '}':
        braces--;
    }
    end++;
  }

  const trailingCharacters = ".,!?;:'\"`";
  while (end > start && trailingCharacters.contains(text[end - 1])) {
    end--;
  }
  return end;
}

void _addFxTweetTextNode(List<MfmNode> nodes, String text) {
  if (text.isEmpty) return;
  final last = nodes.lastOrNull;
  if (last is MfmText) {
    nodes.removeLast();
    nodes.add(MfmText(text: last.text + text));
  } else {
    nodes.add(MfmText(text: text));
  }
}

void _addFxTweetLiteralNodes(
  List<MfmNode> nodes,
  String text, {
  required bool unescape,
  required bool linkifyUrls,
  required bool linkifyPlainEntities,
}) {
  final source = unescape ? _unescapeFxTweetText(text) : text;
  var cursor = 0;
  var plainStart = 0;

  void flushPlain(int end) {
    if (end > plainStart) {
      _addFxTweetTextNode(nodes, source.substring(plainStart, end));
    }
  }

  while (cursor < source.length) {
    final emoji = _fxTweetUnicodeEmojiAt(source, cursor);
    if (emoji != null) {
      flushPlain(cursor);
      nodes.add(emoji);
      cursor += emoji.emoji.length;
      plainStart = cursor;
      continue;
    }

    if (linkifyUrls && _isFxTweetHttpUrlAt(source, cursor)) {
      final end = _fxTweetPlainUrlEnd(source, cursor);
      if (end > cursor) {
        flushPlain(cursor);
        nodes.add(MfmUrl(url: source.substring(cursor, end)));
        cursor = end;
        plainStart = cursor;
        continue;
      }
    }

    if (linkifyPlainEntities && source[cursor] == '@') {
      final precededByWord =
          cursor > 0 && _isFxTweetWordChar(source[cursor - 1]);
      var end = cursor + 1;
      while (end < source.length && _isFxTweetWordChar(source[end])) {
        end++;
      }
      final length = end - cursor - 1;
      if (!precededByWord && length >= 1 && length <= 15) {
        flushPlain(cursor);
        final screenName = source.substring(cursor + 1, end);
        nodes.add(
          MfmLink(
            silent: false,
            url: 'https://twitter.com/${Uri.encodeComponent(screenName)}',
            children: [MfmText(text: '@$screenName')],
          ),
        );
        cursor = end;
        plainStart = cursor;
        continue;
      }
    }

    if (linkifyPlainEntities && source[cursor] == '#') {
      final precededByWord =
          cursor > 0 &&
          (_isFxTweetWordChar(source[cursor - 1]) || source[cursor - 1] == '#');
      var end = cursor + 1;
      while (end < source.length && _isFxTweetHashtagChar(source[end])) {
        end++;
      }
      if (!precededByWord && end > cursor + 1) {
        flushPlain(cursor);
        final hashtag = source.substring(cursor + 1, end);
        nodes.add(
          MfmLink(
            silent: false,
            url: 'https://twitter.com/hashtag/${Uri.encodeComponent(hashtag)}',
            children: [MfmText(text: '#$hashtag')],
          ),
        );
        cursor = end;
        plainStart = cursor;
        continue;
      }
    }

    cursor++;
  }

  flushPlain(source.length);
}

List<MfmNode> _fxTweetLiteralLinkChildren(
  String label, {
  bool unescape = true,
}) {
  final nodes = <MfmNode>[];
  _addFxTweetLiteralNodes(
    nodes,
    label,
    unescape: unescape,
    linkifyUrls: false,
    linkifyPlainEntities: false,
  );
  return nodes.isEmpty ? [const MfmText(text: '')] : nodes;
}

void _trimFxTweetNodes(List<MfmNode> nodes) {
  while (nodes.isNotEmpty) {
    final first = nodes.first;
    if (first is! MfmText) break;
    final trimmed = first.text.trimLeft();
    nodes.removeAt(0);
    if (trimmed.isNotEmpty) {
      nodes.insert(0, MfmText(text: trimmed));
      break;
    }
  }
  while (nodes.isNotEmpty) {
    final last = nodes.last;
    if (last is! MfmText) break;
    final trimmed = last.text.trimRight();
    nodes.removeLast();
    if (trimmed.isNotEmpty) {
      nodes.add(MfmText(text: trimmed));
      break;
    }
  }
}

List<MfmNode>? processPlainFxTweetTextNodes(String? text) {
  if (text == null || text.isEmpty) return null;
  final nodes = <MfmNode>[];
  _addFxTweetLiteralNodes(
    nodes,
    text,
    unescape: false,
    linkifyUrls: true,
    linkifyPlainEntities: true,
  );
  _trimFxTweetNodes(nodes);
  return nodes.isEmpty ? null : nodes;
}

List<MfmNode>? processFxTweetTextNodes(FxTweet? tweet) {
  if (tweet == null) return null;
  final rawText = tweet.rawText;
  if (rawText == null || rawText.text.isEmpty) {
    return processPlainFxTweetTextNodes(tweet.text);
  }

  final length = rawText.text.length;
  final displayStart = _clampedIndex(rawText.displayStart, length);
  final displayEnd = _clampedIndex(rawText.displayEnd ?? length, length);
  if (displayStart >= displayEnd) {
    return processPlainFxTweetTextNodes(tweet.text);
  }

  final displayText = rawText.text.substring(displayStart, displayEnd);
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
        ..sort((a, b) {
          final start = a.start.compareTo(b.start);
          return start != 0 ? start : a.end.compareTo(b.end);
        });

  final nodes = <MfmNode>[];
  var cursor = 0;

  void addLiteralRange(int end) {
    if (end > cursor) {
      _addFxTweetLiteralNodes(
        nodes,
        displayText.substring(cursor, end),
        unescape: true,
        linkifyUrls: true,
        linkifyPlainEntities: false,
      );
    }
  }

  for (final item in facets) {
    final from = _clampedIndex(item.start - displayStart, displayText.length);
    final to = _clampedIndex(item.end - displayStart, displayText.length);
    if (from >= to || from < cursor) continue;
    final isMedia = item.facet.type == 'media';
    final originalText = displayText.substring(from, to);
    final link = isMedia ? null : _facetLink(item.facet, originalText);
    if (!isMedia && link == null) continue;

    addLiteralRange(from);
    if (link != null) {
      nodes.add(
        MfmLink(
          silent: false,
          url: link.url,
          children: _fxTweetLiteralLinkChildren(link.label),
        ),
      );
    }
    cursor = to;
  }

  addLiteralRange(displayText.length);
  _trimFxTweetNodes(nodes);
  if (nodes.isEmpty) {
    return processPlainFxTweetTextNodes(tweet.text);
  }
  return nodes;
}

List<MfmNode>? processFxCommunityNoteTextNodes(FxCommunityNote? note) {
  final text = note?.text;
  if (note == null || text == null || text.isEmpty) return null;
  final entities = [...note.entities]
    ..sort((a, b) {
      final start = a.fromIndex.compareTo(b.fromIndex);
      return start != 0 ? start : a.toIndex.compareTo(b.toIndex);
    });
  final nodes = <MfmNode>[];
  var cursor = 0;

  void addLiteralRange(int end) {
    if (end > cursor) {
      _addFxTweetLiteralNodes(
        nodes,
        text.substring(cursor, end),
        unescape: false,
        linkifyUrls: true,
        linkifyPlainEntities: false,
      );
    }
  }

  for (final entity in entities) {
    final from = _clampedIndex(entity.fromIndex, text.length);
    final to = _clampedIndex(entity.toIndex, text.length);
    if (from >= to || from < cursor || !_isFxTweetHttpUrl(entity.ref.url)) {
      continue;
    }
    addLiteralRange(from);
    final label = text.substring(from, to);
    nodes.add(
      MfmLink(
        silent: false,
        url: entity.ref.url,
        children: _fxTweetLiteralLinkChildren(label, unescape: false),
      ),
    );
    cursor = to;
  }

  addLiteralRange(text.length);
  _trimFxTweetNodes(nodes);
  return nodes.isEmpty ? null : nodes;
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
