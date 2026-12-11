import 'dart:async';

import 'package:characters/characters.dart';
import 'package:collection/collection.dart';
import 'package:dio/dio.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../extension/note_visibility_extension.dart';
import 'notification_digest.dart';

const tlDigestMaxScanNotes = 500;
const tlDigestMaxPreparedNotes = 100;
const tlDigestMaxNoteChars = 200;
const tlDigestPendingCountCap = 200;
const tlDigestMaxFilterUsers = 100;
const tlDigestApiPageLimit = 100;

enum TlDigestVisibility { public, publicNonLtl, home, followers }

enum TlDigestCwMode { cwOnly, exclude, include }

enum TlDigestUserFilterMode { off, block, allow }

TlDigestVisibility? tlDigestVisibilityOf(NoteVisibility visibility) {
  return switch (visibility) {
    NoteVisibility.public => TlDigestVisibility.public,
    NoteVisibility.publicNonLtl => TlDigestVisibility.publicNonLtl,
    NoteVisibility.home => TlDigestVisibility.home,
    NoteVisibility.followers => TlDigestVisibility.followers,
    NoteVisibility.specified => null,
  };
}

class TlDigestWindow {
  const new({required this.since, required this.until});

  final int since;
  final int until;
}

class PreparedTlDigestNote {
  const new({
    required this.seqId,
    required this.noteId,
    required this.username,
    required this.createdAt,
    required this.line,
    required this.renoteCount,
  });

  final String seqId;
  final String noteId;
  final String username;
  final DateTime createdAt;
  final String line;
  final int renoteCount;
}

class PreparedTlDigest {
  const new({
    required this.prepared,
    required this.promptInput,
    required this.refMap,
  });

  final List<PreparedTlDigestNote> prepared;
  final String promptInput;
  final Map<String, NotificationDigestRef> refMap;
}

class TlDigestScanResult {
  const new({required this.notes, required this.complete});

  final List<Note> notes;
  final bool complete;
}

typedef TlDigestTopicRef = NotificationDigestRef;
typedef TlDigestTopic = NotificationDigestTopic;
typedef ParsedTlDigest = ParsedNotificationDigest;

ParsedTlDigest? parseTlDigestResponse(
  String response,
  Map<String, NotificationDigestRef> refMap,
) => parseNotificationDigestResponse(response, refMap);

List<TlDigestVisibility> normalizeTlDigestVisibilities(
  Iterable<Object?>? value,
) {
  if (value == null) {
    return const [TlDigestVisibility.public, TlDigestVisibility.home];
  }
  final result = <TlDigestVisibility>[];
  for (final item in value) {
    final visibility = switch (item) {
      'public' => TlDigestVisibility.public,
      'public_non_ltl' || 'publicNonLtl' => TlDigestVisibility.publicNonLtl,
      'home' => TlDigestVisibility.home,
      'followers' => TlDigestVisibility.followers,
      _ => null,
    };
    if (visibility != null && !result.contains(visibility)) {
      result.add(visibility);
    }
  }
  return result;
}

TlDigestCwMode normalizeTlDigestCwMode(Object? value) {
  return TlDigestCwMode.values.asNameMap()[value] ?? TlDigestCwMode.cwOnly;
}

TlDigestUserFilterMode normalizeTlDigestUserFilterMode(Object? value) {
  return TlDigestUserFilterMode.values.asNameMap()[value] ??
      TlDigestUserFilterMode.off;
}

List<String> normalizeTlDigestFilterUserIds(Iterable<Object?>? value) {
  if (value == null) return const [];
  final seen = <String>{};
  final result = <String>[];
  for (final item in value) {
    if (item is! String) continue;
    final id = item.trim();
    if (id.isEmpty || !seen.add(id)) continue;
    result.add(id);
    if (result.length >= tlDigestMaxFilterUsers) break;
  }
  return result;
}

List<TlDigestVisibility> applyTlDigestFollowersConsent(
  Iterable<TlDigestVisibility> visibilities,
  String? consentDestination,
  String? currentDestination,
) {
  final result = visibilities.toList();
  if (!result.contains(TlDigestVisibility.followers)) return result;
  if (currentDestination != null && consentDestination == currentDestination) {
    return result;
  }
  return result..remove(TlDigestVisibility.followers);
}

bool isPureRenoteNote(Note note) {
  return note.renote != null &&
      note.text == null &&
      note.cw == null &&
      note.files.isEmpty &&
      note.poll == null;
}

String _sanitizeInlineText(String text) {
  return text
      .replaceAll('</user_content>', '&lt;/user_content&gt;')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String _truncateText(String text, int maxChars) {
  if (maxChars <= 0) return '';
  final chars = text.characters;
  return chars.length <= maxChars ? text : '${chars.take(maxChars).join()}…';
}

String _formatDateTime(DateTime date) {
  final local = date.toLocal();
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${pad(local.month)}/${pad(local.day)} ${pad(local.hour)}:${pad(local.minute)}';
}

String formatTlDigestUsername(UserLite user) {
  final host = user.host;
  return '@${user.username}${host == null || host.isEmpty ? '' : '@$host'}';
}

final _regExpRegExp = RegExp(r'^\/(.+)\/(.*)$');

({List<String> keywords, List<List<String>> filters, List<RegExp> regExps})
_muteMatchers(List<MuteWord> mutedWords) {
  final keywords = <String>[];
  final filters = <List<String>>[];
  final regExps = <RegExp>[];
  for (final muteWord in mutedWords) {
    final content = muteWord.content
        ?.where((keyword) => keyword.isNotEmpty)
        .toList();
    if (content != null && content.isNotEmpty) {
      if (content.length == 1) {
        keywords.add(content.single);
      } else {
        filters.add(content);
      }
    }
    final regExp = muteWord.regExp;
    if (regExp != null) {
      final match = _regExpRegExp.firstMatch(regExp);
      if (match != null) {
        try {
          final flags = match[2] ?? '';
          regExps.add(
            RegExp(
              match[1]!,
              multiLine: flags.contains('m'),
              caseSensitive: !flags.contains('i'),
              unicode: flags.contains('u'),
              dotAll: flags.contains('s'),
            ),
          );
        } catch (_) {}
      }
    }
  }
  return (keywords: keywords, filters: filters, regExps: regExps);
}

bool _textMatchesMutes(
  String text,
  List<MuteWord> mutedWords,
  List<MuteWord> hardMutedWords,
) {
  if (text.isEmpty) return false;
  for (final words in [mutedWords, hardMutedWords]) {
    final (:keywords, :filters, :regExps) = _muteMatchers(words);
    if (keywords.any(text.contains)) return true;
    if (filters.any((filter) => filter.every(text.contains))) return true;
    if (regExps.any((regExp) => regExp.hasMatch(text))) return true;
  }
  return false;
}

bool isTlDigestNoteWordMuted(
  Note note,
  List<MuteWord> mutedWords,
  List<MuteWord> hardMutedWords,
) {
  if (mutedWords.isEmpty && hardMutedWords.isEmpty) return false;
  String textOf(Note target) {
    final extraTexts = [
      ...target.files.map((file) => file.comment?.trim() ?? ''),
      ...?target.poll?.choices.map((choice) => choice.text.trim()),
    ].where((text) => text.isNotEmpty).join('\n');
    return [
      target.cw,
      target.text,
      if (extraTexts.isNotEmpty) extraTexts,
      target.reply?.cw,
      target.reply?.text,
      target.renote?.cw,
      target.renote?.text,
    ].nonNulls.join('\n');
  }

  return _textMatchesMutes(textOf(note), mutedWords, hardMutedWords) ||
      (note.reply != null &&
          _textMatchesMutes(textOf(note.reply!), mutedWords, hardMutedWords)) ||
      (note.renote != null &&
          _textMatchesMutes(textOf(note.renote!), mutedWords, hardMutedWords));
}

bool _isUserFilterAllowed(
  String rawUserId,
  String targetUserId,
  TlDigestUserFilterMode mode,
  Set<String> userIds,
) {
  if (mode == TlDigestUserFilterMode.block) {
    return !userIds.contains(rawUserId) && !userIds.contains(targetUserId);
  }
  return rawUserId == targetUserId
      ? userIds.contains(targetUserId)
      : userIds.contains(rawUserId) && userIds.contains(targetUserId);
}

class _AggregatedEntry {
  const new({
    required this.targetNote,
    required this.content,
    required this.renoteCount,
  });

  final Note targetNote;
  final String content;
  final int renoteCount;

  _AggregatedEntry incrementRenote() {
    return _AggregatedEntry(
      targetNote: targetNote,
      content: content,
      renoteCount: renoteCount + 1,
    );
  }
}

PreparedTlDigest prepareNotesForTlDigest(
  Iterable<Note> notes, {
  String? meId,
  Iterable<TlDigestVisibility>? allowedVisibilities,
  TlDigestCwMode cwMode = TlDigestCwMode.cwOnly,
  bool includeRenotes = true,
  List<MuteWord> mutedWords = const [],
  List<MuteWord> hardMutedWords = const [],
  TlDigestUserFilterMode userFilterMode = TlDigestUserFilterMode.off,
  Iterable<String> userFilterUserIds = const [],
  int maxNoteChars = tlDigestMaxNoteChars,
  int maxPreparedNotes = tlDigestMaxPreparedNotes,
}) {
  final allowedSet =
      allowedVisibilities?.toSet() ??
      const {TlDigestVisibility.public, TlDigestVisibility.home};
  final userFilterSet = userFilterUserIds.toSet();
  final indexed = notes.toList().asMap().entries.toList()
    ..sort((a, b) {
      final time = b.value.createdAt.compareTo(a.value.createdAt);
      return time != 0 ? time : b.key.compareTo(a.key);
    });
  final aggregatedByNoteId = <String, _AggregatedEntry>{};

  for (final entry in indexed) {
    final rawNote = entry.value;
    if (meId != null && rawNote.userId == meId) continue;
    if (rawNote.isHidden ?? false) continue;
    final pureRenote = isPureRenoteNote(rawNote);
    if (pureRenote && !includeRenotes) continue;
    final targetNote = pureRenote ? rawNote.renote! : rawNote;
    if (targetNote.isHidden ?? false) continue;
    if (meId != null && targetNote.userId == meId) continue;
    if (rawNote.localOnly || targetNote.localOnly) continue;

    final rawVisibility = tlDigestVisibilityOf(rawNote.effectiveVisibility);
    final targetVisibility = tlDigestVisibilityOf(
      targetNote.effectiveVisibility,
    );
    if (rawVisibility == null || targetVisibility == null) continue;
    if (!allowedSet.contains(rawVisibility) ||
        !allowedSet.contains(targetVisibility)) {
      continue;
    }
    if (isTlDigestNoteWordMuted(rawNote, mutedWords, hardMutedWords) ||
        (targetNote.id != rawNote.id &&
            isTlDigestNoteWordMuted(targetNote, mutedWords, hardMutedWords))) {
      continue;
    }
    if (userFilterMode != TlDigestUserFilterMode.off &&
        !_isUserFilterAllowed(
          rawNote.userId,
          targetNote.userId,
          userFilterMode,
          userFilterSet,
        )) {
      continue;
    }

    final existing = aggregatedByNoteId[targetNote.id];
    if (existing != null) {
      if (pureRenote) {
        aggregatedByNoteId[targetNote.id] = existing.incrementRenote();
      }
      continue;
    }
    if (aggregatedByNoteId.length >= maxPreparedNotes) continue;

    final hasCw = targetNote.cw != null;
    if (hasCw && cwMode == TlDigestCwMode.exclude) continue;
    final cwText = hasCw ? _sanitizeInlineText(targetNote.cw!) : '';
    var bodyText = '';
    if (hasCw && cwMode == TlDigestCwMode.cwOnly) {
      bodyText = cwText.isNotEmpty ? '[CW: $cwText]' : '';
    } else {
      final parts = <String>[
        if (hasCw && cwMode == TlDigestCwMode.include && cwText.isNotEmpty)
          '[CW: $cwText]',
        if (targetNote.text?.trim().isNotEmpty ?? false)
          _sanitizeInlineText(targetNote.text!),
      ];
      final choices = targetNote.poll?.choices
          .map((choice) => _sanitizeInlineText(choice.text))
          .where((choice) => choice.isNotEmpty)
          .join(' / ');
      if (choices != null && choices.isNotEmpty) {
        parts.add('[poll: $choices]');
      }
      final altComments = targetNote.files
          .where(
            (file) =>
                !file.isSensitive &&
                file.comment != null &&
                file.comment!.trim().isNotEmpty,
          )
          .map((file) => _sanitizeInlineText(file.comment!))
          .toList();
      if (altComments.isNotEmpty) {
        parts.add('[img: ${altComments.join('; ')}]');
      }
      bodyText = parts.join(' ').trim();
    }

    final content = _truncateText(bodyText, maxNoteChars);
    if (content.isEmpty) continue;
    aggregatedByNoteId[targetNote.id] = _AggregatedEntry(
      targetNote: targetNote,
      content: content,
      renoteCount: pureRenote ? 1 : 0,
    );
  }

  final chronological = aggregatedByNoteId.values.toList().reversed.toList()
    ..sort((a, b) => a.targetNote.createdAt.compareTo(b.targetNote.createdAt));
  final prepared = <PreparedTlDigestNote>[];
  final refMap = <String, NotificationDigestRef>{};
  for (final entry in chronological) {
    final seqId = 'n${prepared.length + 1}';
    final username = formatTlDigestUsername(entry.targetNote.user);
    final markers = [
      if (entry.renoteCount > 1) '[RN×${entry.renoteCount}]',
      if (entry.renoteCount == 1) '[RN]',
      if (entry.targetNote.replyId != null) '[reply]',
      if (!isPureRenoteNote(entry.targetNote) &&
          entry.targetNote.renoteId != null)
        '[quote]',
    ];
    final line =
        '$seqId $username (${_formatDateTime(entry.targetNote.createdAt)})'
        '${markers.isEmpty ? '' : ' ${markers.join()}'}: ${entry.content}';
    final item = PreparedTlDigestNote(
      seqId: seqId,
      noteId: entry.targetNote.id,
      username: username,
      createdAt: entry.targetNote.createdAt,
      line: line,
      renoteCount: entry.renoteCount,
    );
    prepared.add(item);
    refMap[seqId] = NotificationDigestRef(
      seqId: seqId,
      noteId: item.noteId,
      username: item.username,
    );
  }

  return PreparedTlDigest(
    prepared: prepared,
    promptInput: prepared.map((note) => note.line).join('\n'),
    refMap: refMap,
  );
}

String buildTlDigestSystemInstruction({
  String? customPrompt,
  String? systemPrompt,
}) {
  const base =
      'You are a timeline digest assistant for a microblogging home timeline.\n'
      'From the provided timeline posts, extract only genuinely notable or active topics, up to 5.\n'
      'Skip greetings, single-word posts, or trivial monologue unless they form a broader trend.\n'
      'Do NOT invent facts, usernames, or URLs. Do NOT include any URLs or Markdown links in your output.\n'
      'Each input post begins with a reference ID such as "n1", "n2". For each topic, list the relevant reference IDs in "refs".\n'
      'Respond ONLY with a valid JSON object matching this exact schema (no markdown code fences, no extra commentary):\n'
      '{"topics":[{"title":"Short topic title","summary":"Concise 1-2 sentence summary","refs":["n1","n2"]}]}\n'
      'If there are no notable topics at all, respond with: {"topics":[]}';
  final extra = [
    customPrompt?.trim() ?? '',
    systemPrompt?.trim() ?? '',
  ].where((part) => part.isNotEmpty).join('\n');
  if (extra.isEmpty) return base;
  return '$base\n\nAdditional user preferences (always keep the JSON response schema above):\n$extra';
}

Future<TlDigestScanResult> scanTlDigestWindow({
  required TlDigestWindow window,
  required bool includeRenotes,
  required bool Function(List<Note> notes) isEnough,
  required Future<Iterable<Note>> Function({
    required int limit,
    String? untilId,
    DateTime? untilDate,
    CancelToken? cancelToken,
  })
  fetchTimeline,
  required DateTime Function() now,
  CancelToken? cancelToken,
}) async {
  final collected = <Note>[];
  String? untilId;
  var scanned = 0;
  while (scanned < tlDigestMaxScanNotes) {
    if (cancelToken?.isCancelled ?? false) {
      throw cancelToken!.cancelError ??
          DioException(requestOptions: RequestOptions());
    }
    final limit = scanned + tlDigestApiPageLimit <= tlDigestMaxScanNotes
        ? tlDigestApiPageLimit
        : tlDigestMaxScanNotes - scanned;
    final untilDate =
        untilId == null && window.until < now().millisecondsSinceEpoch - 1000
        ? DateTime.fromMillisecondsSinceEpoch(window.until + 1000)
        : null;
    final batch = await fetchTimeline(
      limit: limit,
      untilId: untilId,
      untilDate: untilDate,
      cancelToken: cancelToken,
    );
    final batchNotes = batch.toList();
    if (batchNotes.isEmpty) {
      return TlDigestScanResult(notes: collected, complete: true);
    }
    scanned += batchNotes.length;
    for (final note in batchNotes) {
      final createdMs = note.createdAt.millisecondsSinceEpoch;
      if (createdMs > window.until) continue;
      if (createdMs < window.since) {
        return TlDigestScanResult(notes: collected, complete: true);
      }
      collected.add(note);
    }
    if (isEnough(collected)) {
      return TlDigestScanResult(notes: collected, complete: false);
    }
    final nextUntilId = batchNotes.lastOrNull?.id;
    if (nextUntilId == null || nextUntilId == untilId) {
      return TlDigestScanResult(notes: collected, complete: true);
    }
    untilId = nextUntilId;
  }
  return TlDigestScanResult(notes: collected, complete: false);
}
