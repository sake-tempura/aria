import 'dart:convert';

import 'package:characters/characters.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../extension/note_visibility_extension.dart';

const notificationDigestLimit = 100;
const notificationDigestMaxTextChars = 240;
const _maxDigestTopics = 8;

class NotificationDigestRef {
  const new({
    required this.seqId,
    required this.noteId,
    required this.username,
  });

  final String seqId;
  final String noteId;
  final String username;
}

class PreparedNotificationDigest {
  const new({
    required this.promptInput,
    required this.count,
    required this.refs,
    required this.includesHomeContent,
    required this.includesFollowersOnlyContent,
  });

  final String promptInput;
  final int count;
  final Map<String, NotificationDigestRef> refs;
  final bool includesHomeContent;
  final bool includesFollowersOnlyContent;
}

class NotificationDigestTopic {
  const new({required this.title, required this.summary, required this.refs});

  final String title;
  final String summary;
  final List<NotificationDigestRef> refs;
}

class ParsedNotificationDigest {
  const new({required this.topics, required this.fallbackText});

  final List<NotificationDigestTopic> topics;
  final String? fallbackText;
}

class _EnvelopeResult {
  const new({required this.invalid, this.topics});

  final bool invalid;
  final List<NotificationDigestTopic>? topics;
}

class _JsonCandidate {
  const new({required this.text, required this.start, required this.end});

  final String text;
  final int start;
  final int end;
}

class _JsonSpanScan {
  const new({required this.candidates, required this.topLevelSpans});

  final List<_JsonCandidate> candidates;
  final List<(int, int)> topLevelSpans;
}

String _clean(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

String _truncate(String text, int maxChars) {
  final chars = _clean(text).characters;
  return chars.length <= maxChars
      ? chars.toString()
      : '${chars.take(maxChars - 1)}…';
}

String _formatTime(DateTime time) {
  final local = time.toLocal();
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${pad(local.month)}/${pad(local.day)} ${pad(local.hour)}:${pad(local.minute)}';
}

String _acct(UserLite? user) {
  if (user == null) return '@unknown';
  final host = user.host;
  return '@${user.username}${host == null || host.isEmpty ? '' : '@$host'}';
}

/// Builds the notification input sent to an external LLM.
///
/// This intentionally hides the existence of direct/local-only notes and hides
/// followers-only note bodies, matching misskey-tempura's notification digest.
PreparedNotificationDigest prepareNotificationsForDigest(
  Iterable<INotificationsResponse> notifications,
) {
  final lines = <String>[];
  final refs = <String, NotificationDigestRef>{};
  var includesHomeContent = false;
  var includesFollowersOnlyContent = false;

  for (final notification in notifications) {
    final note = notification.note;
    final visibility = note?.effectiveVisibility;
    if (note != null &&
        (visibility == NoteVisibility.specified || note.localOnly)) {
      continue;
    }

    final seqId = 'n${lines.length + 1}';
    final username = _acct(notification.user);
    final parts = [
      '$seqId $username (${_formatTime(notification.createdAt)}) [${notification.type?.name ?? 'unknown'}]',
      if (notification.reaction case final reaction?) 'reaction: $reaction',
    ];
    if (note != null) {
      final bodyAllowed =
          visibility == NoteVisibility.public ||
          visibility == NoteVisibility.publicNonLtl ||
          visibility == NoteVisibility.home;
      if (bodyAllowed) {
        includesHomeContent =
            includesHomeContent || visibility == NoteVisibility.home;
        final cw = _truncate(note.cw ?? '', 80);
        final text = _truncate(note.text ?? '', notificationDigestMaxTextChars);
        final content = [
          if (cw.isNotEmpty) '[CW: $cw]',
          if (text.isNotEmpty) text,
        ].join(' ');
        if (content.isNotEmpty) parts.add('note: $content');
      } else if (visibility == NoteVisibility.followers) {
        includesFollowersOnlyContent = true;
        parts.add('note: (followers-only content omitted)');
      }
      refs[seqId] = NotificationDigestRef(
        seqId: seqId,
        noteId: note.id,
        username: username,
      );
    }
    lines.add(parts.join(' '));
  }

  return PreparedNotificationDigest(
    promptInput: lines.join('\n'),
    count: lines.length,
    refs: Map.unmodifiable(refs),
    includesHomeContent: includesHomeContent,
    includesFollowersOnlyContent: includesFollowersOnlyContent,
  );
}

String buildNotificationDigestPrompt() {
  return [
    'You are a notification digest assistant for a microblogging user.',
    'Group the provided notifications into important or actionable topics, up to 5.',
    'Prioritize mentions, replies, quotes, and concrete questions over passive reactions.',
    'Do NOT invent facts, usernames, or URLs. Do NOT include URLs or Markdown links in your output.',
    'Each input notification begins with a reference ID such as "n1", "n2". For each topic, list the relevant reference IDs in "refs".',
    'Respond ONLY with a valid JSON object matching this exact schema (no markdown code fences, no extra commentary):',
    '{"topics":[{"title":"Short topic title","summary":"Concise 1-2 sentence summary","refs":["n1","n2"]}]}',
    'If there are no important notifications, respond with: {"topics":[]}',
  ].join('\n');
}

String _stripUrls(String text) {
  return text
      .replaceAll(RegExp(r'https?://\S+', caseSensitive: false), '[URL]')
      .trim();
}

String? _normalizeSeqRef(Object? value) {
  if (value case final int number when number > 0) return 'n$number';
  if (value is! String) return null;
  final match = RegExp(
    r'^#?n?(\d+)$',
    caseSensitive: false,
  ).firstMatch(value.trim());
  final number = match?.group(1);
  return number == null ? null : 'n$number';
}

Map<dynamic, dynamic>? _findDigestEnvelope(Object? value, [int depth = 0]) {
  if (depth > 6 || value == null) return null;
  if (value is Map) {
    if (value.containsKey('topics')) return value;
    for (final item in value.values) {
      final found = _findDigestEnvelope(item, depth + 1);
      if (found != null) return found;
    }
    return null;
  }
  if (value is List) {
    for (final item in value) {
      final found = _findDigestEnvelope(item, depth + 1);
      if (found != null) return found;
    }
  }
  return null;
}

NotificationDigestTopic? _convertTopic(
  Object? item,
  Map<String, NotificationDigestRef> refMap,
) {
  if (item is! Map) return null;
  final title = item['title'] is String ? (item['title'] as String).trim() : '';
  final summary = item['summary'] is String
      ? (item['summary'] as String).trim()
      : '';
  if (title.isEmpty && summary.isEmpty) return null;

  final rawRefs = item['refs'];
  final seenNoteIds = <String>{};
  final refs = <NotificationDigestRef>[];
  if (rawRefs is List) {
    for (final rawRef in rawRefs) {
      final seqId = _normalizeSeqRef(rawRef);
      if (seqId == null) continue;
      final mapped = refMap[seqId];
      if (mapped == null || !seenNoteIds.add(mapped.noteId)) continue;
      refs.add(mapped);
    }
  }

  return NotificationDigestTopic(
    title: _stripUrls(title.isEmpty ? 'Topic' : title),
    summary: _stripUrls(summary),
    refs: refs,
  );
}

bool _isJsonPrimitive(String text) {
  try {
    final decoded = jsonDecode(text);
    return decoded is! Map && decoded is! List;
  } catch (_) {
    return false;
  }
}

_EnvelopeResult? _parseEnvelopeText(
  String text,
  Map<String, NotificationDigestRef> refMap,
) {
  Object? decoded;
  try {
    decoded = jsonDecode(text);
  } catch (_) {
    return null;
  }
  final envelope = _findDigestEnvelope(decoded);
  if (envelope == null) return null;
  final rawTopics = envelope['topics'];
  if (rawTopics is! List) return const _EnvelopeResult(invalid: true);
  final topics = rawTopics
      .take(_maxDigestTopics)
      .map((item) => _convertTopic(item, refMap))
      .nonNulls
      .toList();
  if (topics.isEmpty && rawTopics.isNotEmpty) {
    return const _EnvelopeResult(invalid: true);
  }
  return _EnvelopeResult(invalid: false, topics: topics);
}

Map<int, int> _buildBracketMatches(String body) {
  final matches = <int, int>{};
  final opens = <int>[];
  var inString = false;
  var escaped = false;
  for (var index = 0; index < body.length; index++) {
    final char = body[index];
    if (inString) {
      if (escaped) {
        escaped = false;
      } else if (char == r'\') {
        escaped = true;
      } else if (char == '"') {
        inString = false;
      }
      continue;
    }
    if (char == '"') {
      inString = true;
    } else if (char == '{' || char == '[') {
      opens.add(index);
    } else if (char == '}' || char == ']') {
      final open = opens.isEmpty ? null : opens.removeLast();
      if (open != null) matches[open] = index;
    }
  }
  return matches;
}

List<(int, int)> _collectTopLevelSpans(Map<int, int> matches) {
  final spans = <(int, int)>[];
  var outerEnd = 0;
  final entries = matches.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  for (final entry in entries) {
    if (entry.key < outerEnd) continue;
    final end = entry.value + 1;
    spans.add((entry.key, end));
    outerEnd = end;
  }
  return spans;
}

_JsonSpanScan _scanJsonSpans(String body) {
  final matches = _buildBracketMatches(body);
  final candidates = <_JsonCandidate>[];
  for (var index = 0; index < body.length; index++) {
    if (body[index] != '{' && body[index] != '[') continue;
    final end = matches[index];
    if (end == null) continue;
    candidates.add(
      _JsonCandidate(
        text: body.substring(index, end + 1),
        start: index,
        end: end + 1,
      ),
    );
    if (candidates.length >= 32) break;
  }
  return _JsonSpanScan(
    candidates: candidates,
    topLevelSpans: _collectTopLevelSpans(matches),
  );
}

const _knownFenceLanguages = {
  'json',
  'jsonc',
  'json5',
  'typescript',
  'ts',
  'javascript',
  'js',
  'markdown',
  'md',
  'yaml',
  'yml',
  'html',
  'css',
  'scss',
  'text',
  'txt',
  'plaintext',
  'python',
  'py',
  'xml',
  'sql',
  'sh',
  'bash',
  'shell',
  'diff',
  'csv',
};

bool _isJsonEnvelopeStart(String text) {
  final trimmed = text.trimLeft();
  return trimmed.startsWith('{') || trimmed.startsWith('[');
}

Object? _parseJsonPrefix(String text) {
  final candidate = text.trimLeft();
  if (!_isJsonEnvelopeStart(candidate)) return null;
  final end = _buildBracketMatches(candidate)[0];
  if (end == null) return null;
  try {
    return jsonDecode(candidate.substring(0, end + 1));
  } catch (_) {
    return null;
  }
}

bool _startsWithParsableJson(String text) {
  return _parseJsonPrefix(text) != null;
}

bool _startsWithParsableDigestJson(String text) {
  final parsed = _parseJsonPrefix(text);
  return parsed != null && _findDigestEnvelope(parsed) != null;
}

bool _isParsableJsonText(String text) {
  try {
    jsonDecode(text);
    return true;
  } catch (_) {
    return false;
  }
}

String _stripFenceInfoString(String rest, [String continuation = '']) {
  if (rest.isEmpty) return '';
  final match = RegExp(r'^([A-Za-z][\w+#.-]*)([\s\S]*)$').firstMatch(rest);
  if (match == null) return rest;
  final token = match.group(1)!;
  final after = match.group(2)!;
  final tail = after.trim();
  if (tail.isEmpty) return '';
  if (_startsWithParsableDigestJson(tail) &&
      RegExp(r'^[A-Za-z][\w+#.-]*$').hasMatch(token)) {
    return tail;
  }
  final multilineJsonText = continuation.isEmpty
      ? tail
      : '$tail\n$continuation';
  if (_startsWithParsableDigestJson(multilineJsonText)) {
    return tail;
  }
  if (_startsWithParsableJson(multilineJsonText) &&
      _knownFenceLanguages.contains(token.toLowerCase())) {
    return tail;
  }
  if (RegExp(r'^\s').hasMatch(after) &&
      _knownFenceLanguages.contains(token.toLowerCase())) {
    return tail;
  }
  return rest;
}

class _FenceUnwrap {
  const new({required this.body, required this.trailingText});

  final String body;
  final String trailingText;
}

_FenceUnwrap _unwrapWholeFence(String trimmed) {
  if (!trimmed.startsWith('```') || trimmed.startsWith('````')) {
    return _FenceUnwrap(body: trimmed, trailingText: '');
  }

  String unwrapInlineBody(String inner) {
    if (RegExp(r'^[A-Za-z][\w+#.-]*[.!?。]$').hasMatch(inner) &&
        !_knownFenceLanguages.contains(inner.toLowerCase())) {
      return inner;
    }
    return _stripFenceInfoString(inner);
  }

  final lines = trimmed.split('\n');
  final openingRest = lines.first.trim().substring(3);
  var searchIndex = 0;
  while (searchIndex < openingRest.length) {
    final inlineCloseIndex = openingRest.indexOf('```', searchIndex);
    if (inlineCloseIndex < 0) break;
    final inner = openingRest.substring(0, inlineCloseIndex).trim();
    final inlineBody = unwrapInlineBody(inner);
    final sameLineTrailing = openingRest.substring(inlineCloseIndex + 3).trim();
    if (sameLineTrailing.isEmpty || _isParsableJsonText(inlineBody)) {
      return _FenceUnwrap(
        body: inlineBody,
        trailingText: [
          if (sameLineTrailing.isNotEmpty) sameLineTrailing,
          ...lines.sublist(1),
        ].join('\n').trim(),
      );
    }
    searchIndex = inlineCloseIndex + 3;
  }

  if (lines.length < 2) {
    return _FenceUnwrap(body: trimmed, trailingText: '');
  }

  var closingIndex = -1;
  var closingStartsLine = false;
  var inlineContent = '';
  for (var index = 1; index < lines.length; index++) {
    final line = lines[index].trim();
    if (line.startsWith('```')) {
      closingIndex = index;
      closingStartsLine = true;
      break;
    }
    if (line.endsWith('```') && line.length > 3) {
      closingIndex = index;
      inlineContent = line.substring(0, line.length - 3).trim();
      break;
    }
  }
  if (closingIndex < 0) {
    return _FenceUnwrap(body: trimmed, trailingText: '');
  }

  final contentLines = [
    ...lines.sublist(1, closingIndex),
    if (inlineContent.isNotEmpty) inlineContent,
  ];
  final closingLine = lines[closingIndex].trim();
  final sameLineTrailing = closingStartsLine && closingLine.length > 3
      ? closingLine.substring(3).trim()
      : '';
  final trailingText = [
    if (sameLineTrailing.isNotEmpty) sameLineTrailing,
    ...lines.sublist(closingIndex + 1),
  ].join('\n').trim();

  final firstContent = _stripFenceInfoString(
    openingRest.trim(),
    contentLines.join('\n'),
  );
  return _FenceUnwrap(
    body: [
      if (firstContent.isNotEmpty) firstContent,
      ...contentLines,
    ].join('\n').trim(),
    trailingText: trailingText,
  );
}

String _cleanFallbackText(String text) {
  return text
      .split('\n')
      .map((line) => line.replaceAll('```', '').trim())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

bool _hasOutsideProse(String body, List<(int, int)> spans) {
  final outside = StringBuffer();
  var cursor = 0;
  for (final (start, end) in spans) {
    outside.write(body.substring(cursor, start));
    cursor = end;
  }
  outside.write(body.substring(cursor));
  return RegExp(r'[^\s`]').hasMatch(outside.toString());
}

/// Parses a notification digest response into structured topics.
///
/// Returns null for malformed digest envelopes. Plain prose is preserved as
/// fallback text, while valid refs are resolved only when they exist in the
/// input notification map.
ParsedNotificationDigest? parseNotificationDigestResponse(
  String response,
  Map<String, NotificationDigestRef> refMap,
) {
  return _parseNotificationDigestResponse(response, refMap, 0);
}

ParsedNotificationDigest? _parseNotificationDigestResponse(
  String response,
  Map<String, NotificationDigestRef> refMap,
  int depth,
) {
  final trimmed = response
      .trim()
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');
  if (trimmed.isEmpty) return null;
  final fence = _unwrapWholeFence(trimmed);
  final body = fence.body;
  Object? decodedBody;
  var bodyIsJson = true;
  try {
    decodedBody = jsonDecode(body);
  } catch (_) {
    bodyIsJson = false;
  }
  final bodyIsNonDigestJson =
      bodyIsJson && _findDigestEnvelope(decodedBody) == null;
  if ((body.isEmpty || bodyIsNonDigestJson) && fence.trailingText.isNotEmpty) {
    if (depth >= 8) return null;
    return _parseNotificationDigestResponse(
      fence.trailingText,
      refMap,
      depth + 1,
    );
  }
  if (body.isEmpty) return null;

  ParsedNotificationDigest withTrailingText(ParsedNotificationDigest parsed) {
    final trailing = _stripUrls(_cleanFallbackText(fence.trailingText));
    if (trailing.isEmpty) return parsed;
    return ParsedNotificationDigest(
      topics: parsed.topics,
      fallbackText: parsed.fallbackText == null
          ? trailing
          : '${parsed.fallbackText}\n$trailing',
    );
  }

  if (_isJsonPrimitive(body)) return null;
  final whole = _parseEnvelopeText(body, refMap);
  if (whole?.invalid ?? false) return null;
  if (whole?.topics case final topics?) {
    return withTrailingText(
      ParsedNotificationDigest(topics: topics, fallbackText: null),
    );
  }
  if (whole == null && bodyIsJson) return null;

  final scan = _scanJsonSpans(body);
  final candidates = scan.candidates;
  _JsonCandidate? adoptedCandidate;
  List<NotificationDigestTopic>? adoptedTopics;
  var sawInvalidEnvelope = false;
  for (final candidate in candidates) {
    final envelope = _parseEnvelopeText(candidate.text, refMap);
    if (envelope?.topics case final topics?) {
      adoptedCandidate = candidate;
      adoptedTopics = topics;
      break;
    }
    sawInvalidEnvelope = sawInvalidEnvelope || (envelope?.invalid ?? false);
  }
  if (sawInvalidEnvelope && adoptedCandidate == null) return null;

  var outside = body;
  final removalTarget =
      adoptedCandidate ??
      candidates.where((candidate) {
        try {
          jsonDecode(candidate.text);
          return true;
        } catch (_) {
          return false;
        }
      }).firstOrNull;
  if (removalTarget != null) {
    outside =
        '${body.substring(0, removalTarget.start)}\n${body.substring(removalTarget.end)}';
  }
  final fallbackText = _stripUrls(_cleanFallbackText(outside));

  if (adoptedTopics != null && !_hasOutsideProse(body, scan.topLevelSpans)) {
    return withTrailingText(
      ParsedNotificationDigest(
        topics: adoptedTopics,
        fallbackText: fallbackText.isEmpty ? null : fallbackText,
      ),
    );
  }
  if (fallbackText.isNotEmpty) {
    return withTrailingText(
      ParsedNotificationDigest(topics: const [], fallbackText: fallbackText),
    );
  }
  if (adoptedTopics != null) {
    return withTrailingText(
      ParsedNotificationDigest(topics: adoptedTopics, fallbackText: null),
    );
  }
  return withTrailingText(
    const ParsedNotificationDigest(topics: [], fallbackText: null),
  );
}
