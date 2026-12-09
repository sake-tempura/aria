import 'package:characters/characters.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../extension/note_visibility_extension.dart';

const notificationDigestLimit = 100;
const notificationDigestMaxTextChars = 240;

class PreparedNotificationDigest {
  const new({
    required this.promptInput,
    required this.count,
    required this.includesHomeContent,
    required this.includesFollowersOnlyContent,
  });

  final String promptInput;
  final int count;
  final bool includesHomeContent;
  final bool includesFollowersOnlyContent;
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
    final parts = [
      '$seqId ${_acct(notification.user)} (${_formatTime(notification.createdAt)}) [${notification.type?.name ?? 'unknown'}]',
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
    }
    lines.add(parts.join(' '));
  }

  return PreparedNotificationDigest(
    promptInput: lines.join('\n'),
    count: lines.length,
    includesHomeContent: includesHomeContent,
    includesFollowersOnlyContent: includesFollowersOnlyContent,
  );
}
