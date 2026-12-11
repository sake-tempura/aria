import 'package:characters/characters.dart';

class const ProfileSummaryInput({
  required final String userContent,
  required final int includedNoteCount,
  required final int omittedNoteCount,
  required final int truncatedNoteCount,
});

class const TruncatedProfileText({
  required final String text,
  required final bool truncated,
});

String normalizeProfileSummaryInlineText(String text) {
  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

TruncatedProfileText truncateProfileSummaryText(String text, int maxChars) {
  final chars = text.characters;
  if (chars.length <= maxChars) {
    return TruncatedProfileText(text: text, truncated: false);
  }
  final end = maxChars <= 0 ? 0 : maxChars - 1;
  return TruncatedProfileText(
    text: '${chars.take(end).join()}…',
    truncated: true,
  );
}

int _perNoteCharLimit(int noteCount) {
  if (noteCount <= 30) return 1200;
  if (noteCount <= 300) return 500;
  return 240;
}

ProfileSummaryInput buildProfileSummaryInput({
  required String? name,
  required String? location,
  required String? description,
  required List<String> notesTexts,
  required int maxChars,
}) {
  final noteCharLimit = _perNoteCharLimit(notesTexts.length);
  final normalizedDescription = truncateProfileSummaryText(
    normalizeProfileSummaryInlineText(description ?? ''),
    1000,
  ).text;
  final header = [
    'プロフィール情報:',
    '名前: ${name ?? ''}',
    '場所: ${location ?? ''}',
    '自己紹介: $normalizedDescription',
    '',
    '投稿 (新しい順。1件あたり最大$noteCharLimit文字):',
  ].join('\n');

  const omittedNoticeReserve = 96;
  var usedChars = header.characters.length + omittedNoticeReserve;
  final lines = <String>[];
  var truncatedNoteCount = 0;

  for (final rawText in notesTexts) {
    final normalized = normalizeProfileSummaryInlineText(rawText);
    if (normalized.isEmpty) continue;
    final truncated = truncateProfileSummaryText(normalized, noteCharLimit);
    if (truncated.truncated) truncatedNoteCount++;
    final line = '- ${truncated.text}';
    final lineChars = line.characters.length + 1;
    if (usedChars + lineChars > maxChars) continue;
    lines.add(line);
    usedChars += lineChars;
  }

  final omittedNoteCount = notesTexts.length - lines.length;
  final notices = <String>[
    if (truncatedNoteCount > 0) '$truncatedNoteCount件の投稿は長いため途中まで',
    if (omittedNoteCount > 0) '$omittedNoteCount件の投稿は文字数上限のため省略',
  ];
  final notice = notices.isEmpty ? '' : '\n\n注: ${notices.join('、')}されています。';
  var userContent = '$header\n${lines.join('\n')}$notice';
  if (userContent.characters.length > maxChars) {
    userContent = truncateProfileSummaryText(userContent, maxChars).text;
  }

  return ProfileSummaryInput(
    userContent: userContent,
    includedNoteCount: lines.length,
    omittedNoteCount: omittedNoteCount,
    truncatedNoteCount: truncatedNoteCount,
  );
}
