import 'package:misskey_dart/misskey_dart.dart';

bool _matchesTriState(CustomTimelineFilter? filter, bool target) {
  return switch (filter) {
    CustomTimelineFilter.exclude => !target,
    CustomTimelineFilter.only => target,
    _ => true,
  };
}

bool _matchesReply(CustomTimelineReplyFilter? filter, Note note) {
  final isReply =
      note.replyId != null &&
      (note.reply == null || note.reply?.userId != note.userId);
  return switch (filter) {
    CustomTimelineReplyFilter.exclude => !isReply,
    CustomTimelineReplyFilter.only => note.replyId != null,
    _ => true,
  };
}

bool _isPureRenote(Note note) {
  return note.renoteId != null &&
      note.text == null &&
      note.cw == null &&
      note.replyId == null &&
      note.fileIds.isEmpty &&
      note.poll == null;
}

bool _matchesVisibility(CustomTimelineVisibilityFilter? filter, Note note) {
  return switch (filter) {
    CustomTimelineVisibilityFilter.publicNonLtl => note.dontShowOnLtl,
    CustomTimelineVisibilityFilter.public =>
      note.visibility == NoteVisibility.public && !note.dontShowOnLtl,
    CustomTimelineVisibilityFilter.home =>
      note.visibility == NoteVisibility.home,
    CustomTimelineVisibilityFilter.followers =>
      note.visibility == NoteVisibility.followers,
    CustomTimelineVisibilityFilter.specified =>
      note.visibility == NoteVisibility.specified,
    _ => true,
  };
}

String _keywordText(Note note) {
  return [
    note.text,
    note.cw,
    note.renote?.text,
    note.renote?.cw,
  ].whereType<String>().join('\n').toLowerCase();
}

/// Mirrors Tempura's packed-note post filtering for streaming custom timelines.
bool matchesCustomTimelineRequest(
  Note note,
  NotesCustomTimelineRequest request, {
  bool excludeSensitive = false,
}) {
  if (excludeSensitive && note.files.any((file) => file.isSensitive)) {
    return false;
  }
  if (request.userIds.isNotEmpty && !request.userIds.contains(note.userId)) {
    return false;
  }
  final contentSensitiveFiltering =
      request.includeKeywords.isNotEmpty ||
      request.excludeKeywords.isNotEmpty ||
      (request.renoteFilter ?? CustomTimelineFilter.all) !=
          CustomTimelineFilter.all ||
      (request.fileFilter ?? CustomTimelineFilter.all) !=
          CustomTimelineFilter.all ||
      (request.cwFilter ?? CustomTimelineFilter.all) !=
          CustomTimelineFilter.all ||
      (request.pollFilter ?? CustomTimelineFilter.all) !=
          CustomTimelineFilter.all ||
      (request.quoteFilter ?? CustomTimelineFilter.all) !=
          CustomTimelineFilter.all;
  if ((note.isHidden ?? false) && contentSensitiveFiltering) {
    return false;
  }

  final text = _keywordText(note);
  final includeKeywords = request.includeKeywords
      .map((keyword) => keyword.trim().toLowerCase())
      .where((keyword) => keyword.isNotEmpty)
      .toList();
  if (includeKeywords.isNotEmpty &&
      !includeKeywords.any((keyword) => text.contains(keyword))) {
    return false;
  }
  if (request.excludeKeywords
      .map((keyword) => keyword.trim().toLowerCase())
      .where((keyword) => keyword.isNotEmpty)
      .any((keyword) => text.contains(keyword))) {
    return false;
  }

  final pureRenote = _isPureRenote(note);
  if (!_matchesTriState(request.renoteFilter, pureRenote)) {
    return false;
  }
  if (!_matchesTriState(request.fileFilter, note.fileIds.isNotEmpty)) {
    return false;
  }
  if (!_matchesTriState(request.cwFilter, note.cw != null)) {
    return false;
  }
  if (!_matchesTriState(
    request.pollFilter,
    note.poll != null || (note.hasPoll ?? false),
  )) {
    return false;
  }
  if (!_matchesTriState(
    request.quoteFilter,
    note.renoteId != null && !pureRenote,
  )) {
    return false;
  }
  if (!_matchesTriState(request.localOnlyFilter, note.localOnly)) {
    return false;
  }
  if (!_matchesTriState(request.channelFilter, note.channelId != null)) {
    return false;
  }
  if (!_matchesReply(request.replyFilter, note)) {
    return false;
  }
  return _matchesVisibility(request.visibilityFilter, note);
}
