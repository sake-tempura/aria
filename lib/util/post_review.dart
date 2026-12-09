import 'dart:convert';

import 'package:misskey_dart/misskey_dart.dart';

import '../model/post_file.dart';

class PostReviewAltText {
  const new({required this.fileIndex, required this.alt});

  final int fileIndex;
  final String alt;
}

class PostReviewCw {
  const new({
    required this.needed,
    required this.reason,
    required this.suggestion,
  });

  final bool needed;
  final String reason;
  final String suggestion;
}

class PostReviewResult {
  const new({
    required this.summary,
    required this.suggestions,
    required this.cw,
    required this.altTexts,
  });

  final String summary;
  final List<String> suggestions;
  final PostReviewCw cw;
  final List<PostReviewAltText> altTexts;
}

class PostReviewMediaFile {
  const new({required this.file, required this.fileIndex});

  final DriveFile file;
  final int fileIndex;
}

Map<String, dynamic>? _record(Object? value) {
  return value is Map<String, dynamic> ? value : null;
}

String _string(Object? value) {
  return value is String ? value.trim() : '';
}

Map<String, dynamic>? _extractJsonObject(String text) {
  final trimmed = text
      .trim()
      .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
      .replaceFirst(RegExp(r'\s*```$'), '')
      .trim();
  final start = trimmed.indexOf('{');
  final end = trimmed.lastIndexOf('}');
  if (start < 0 || end <= start) return null;
  try {
    return _record(jsonDecode(trimmed.substring(start, end + 1)));
  } catch (_) {
    return null;
  }
}

PostReviewResult? parsePostReviewResponse(String text) {
  final root = _extractJsonObject(text);
  if (root == null ||
      !['summary', 'suggestions', 'cw', 'altTexts'].any(root.containsKey)) {
    return null;
  }
  final cw = _record(root['cw']);
  final altTexts = switch (root['altTexts']) {
    final List<dynamic> items =>
      items
          .map(_record)
          .nonNulls
          .map((item) {
            final fileIndex = switch (item['fileIndex']) {
              final num value => value.floor(),
              _ => -1,
            };
            final alt = _string(item['alt']);
            if (fileIndex <= 0 || alt.isEmpty) return null;
            return PostReviewAltText(fileIndex: fileIndex, alt: alt);
          })
          .nonNulls
          .toList(),
    _ => <PostReviewAltText>[],
  };
  return PostReviewResult(
    summary: _string(root['summary']),
    suggestions: switch (root['suggestions']) {
      final List<dynamic> items =>
        items.map(_string).where((item) => item.isNotEmpty).toList(),
      _ => <String>[],
    },
    cw: PostReviewCw(
      needed: cw?['needed'] == true,
      reason: _string(cw?['reason']),
      suggestion: _string(cw?['suggestion']),
    ),
    altTexts: altTexts,
  );
}

List<PostReviewMediaFile> selectPostReviewMediaFiles(List<DriveFile> files) {
  return files.indexed
      .expand((entry) {
        final (index, file) = entry;
        if (!file.type.startsWith('image/') ||
            file.type.toLowerCase().contains('gif')) {
          return const <PostReviewMediaFile>[];
        }
        return [PostReviewMediaFile(file: file, fileIndex: index + 1)];
      })
      .take(4)
      .toList();
}

bool hasPostReviewableContent({
  required String text,
  required String? cw,
  required List<DriveFile> files,
}) {
  return text.trim().isNotEmpty ||
      (cw?.trim().isNotEmpty ?? false) ||
      selectPostReviewMediaFiles(files).isNotEmpty;
}

bool hasPostReviewableDraftContent({
  required String? text,
  required String? cw,
  required List<PostFile> files,
}) {
  return (text?.trim().isNotEmpty ?? false) ||
      (cw?.trim().isNotEmpty ?? false) ||
      files.any(
        (file) =>
            (file.type?.startsWith('image/') ?? false) &&
            !(file.type?.toLowerCase().contains('gif') ?? false),
      );
}

String _normalizeInline(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim();

String buildPostReviewUserContent({
  required String text,
  required String? cw,
  required List<PostReviewMediaFile> files,
}) {
  final fileLines = files.map((media) {
    final file = media.file;
    return [
      '- fileIndex: ${media.fileIndex}',
      'name: ${file.name}',
      'type: ${file.type}',
      'sensitive: ${file.isSensitive ? 'yes' : 'no'}',
      'existingAlt: ${file.comment ?? ''}',
    ].join(' ');
  });
  final currentCw = cw?.trim();
  final normalizedText = _normalizeInline(text);
  return [
    '投稿下書き:',
    if (normalizedText.isEmpty) '(本文なし)' else normalizedText,
    '',
    if (currentCw?.isNotEmpty ?? false) '現在のCW: $currentCw' else '現在のCW: (なし)',
    '',
    '添付ファイル:',
    if (fileLines.isEmpty) '(なし)' else ...fileLines,
  ].join('\n');
}

String buildPostReviewPrompt() {
  return [
    'You are a pre-post review assistant for a microblogging draft.',
    'Review the draft text and attached images. Do not rewrite the whole post unless a small concrete improvement is needed.',
    'Check: unclear or risky wording, missing content warning, missing image alt text, and whether the post is understandable.',
    'For altTexts, write concise Japanese alt text only for images whose content is actually attached to this request and visible to you, and only when the image does not already have useful alt text. Use the fileIndex from the input. If no image content is attached, an image cannot be seen, or useful alt text already exists for that image, omit that image from altTexts rather than guessing from file names.',
    'Set cw.needed=true only when a content warning is genuinely useful (sensitive imagery, spoilers, violence, sexual content, flashing imagery, heavy topics, or similar).',
    'Respond ONLY with a valid JSON object in this exact schema, without markdown fences:',
    '{"summary":"one sentence overall assessment","suggestions":["short concrete suggestion"],"cw":{"needed":false,"reason":"","suggestion":""},"altTexts":[{"fileIndex":1,"alt":"concise alt text"}]}',
    'Use empty arrays or empty strings when there is nothing to suggest.',
  ].join('\n');
}
