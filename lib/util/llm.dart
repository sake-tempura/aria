import 'dart:math';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../extension/note_visibility_extension.dart';
import '../i18n/strings.g.dart';
import '../model/account.dart';
import '../model/tempura/llm_settings.dart';
import '../provider/api/misskey_provider.dart';
import '../provider/llm/llm_service_provider.dart';
import '../provider/llm/llm_settings_notifier_provider.dart';
import '../provider/notes_notifier_provider.dart';
import '../view/dialog/confirmation_dialog.dart';
import 'future_with_dialog.dart';
import 'profile_summary_input.dart';

Future<bool> confirmLlmUse({
  required BuildContext context,
  NoteVisibility? visibility,
  bool localOnly = false,
}) {
  final effectiveVisibility = visibility ?? NoteVisibility.public;
  final needsConfirmation =
      localOnly ||
      effectiveVisibility != NoteVisibility.public &&
          effectiveVisibility != NoteVisibility.publicNonLtl;
  if (!needsConfirmation) return Future.value(true);
  return confirm(
    context,
    title: Text(t.aria.llmPrivacy),
    message: t.aria.llmPrivateContentConfirm,
  );
}

Future<String?> generateWithLlm({
  required BuildContext context,
  required WidgetRef ref,
  required Account account,
  required String text,
  required String prompt,
  required String purpose,
  NoteVisibility? visibility,
  bool localOnly = false,
  List<String>? fileUris,
}) async {
  final llmService = ref.read(tempuraLlmServiceProvider(account));
  final effectiveVisibility = visibility ?? NoteVisibility.public;
  final needsConfirmation =
      localOnly ||
      effectiveVisibility != NoteVisibility.public &&
          effectiveVisibility != NoteVisibility.publicNonLtl;
  if (needsConfirmation) {
    final confirmed = await confirm(
      context,
      title: Text(t.aria.llmPrivacy),
      message: t.aria.llmPrivateContentConfirm,
    );
    if (!confirmed || !context.mounted) return null;
  }
  return await llmService.generate(
    text: text,
    prompt: prompt,
    purpose: purpose,
    fileUris: fileUris,
  );
}

Future<void> showNoteLlmSummary({
  required BuildContext context,
  required WidgetRef ref,
  required Account account,
  required Note note,
}) async {
  final overlayState = Overlay.of(context, rootOverlay: true);
  final uiContext = overlayState.context;
  final notesNotifier = ref.read(notesNotifierProvider(account).notifier);
  final llmService = ref.read(tempuraLlmServiceProvider(account));
  final ancestorTexts = <String>[];
  var includesHomeContent = note.effectiveVisibility == NoteVisibility.home;
  var replyId = note.replyId;
  var reply = note.reply;
  for (var depth = 0; depth < 5 && replyId != null; depth++) {
    Note? parent = reply?.id == replyId ? reply : null;
    try {
      parent ??= await notesNotifier.show(replyId);
    } catch (_) {
      break;
    }
    final visibility = parent.effectiveVisibility;
    final canIncludeBody =
        !parent.localOnly &&
        (visibility == NoteVisibility.public ||
            visibility == NoteVisibility.publicNonLtl ||
            visibility == NoteVisibility.home);
    if (canIncludeBody && (parent.text?.isNotEmpty ?? false)) {
      ancestorTexts.insert(0, parent.text!);
      includesHomeContent =
          includesHomeContent || visibility == NoteVisibility.home;
    }
    replyId = parent.replyId;
    reply = parent.reply;
  }
  final targetText = [
    if (note.cw case final cw?) 'CW: $cw',
    note.text ?? '',
  ].join('\n');
  final text = [
    if (ancestorTexts.isNotEmpty)
      '会話の文脈 (参考データ。要約対象ではない):\n${ancestorTexts.join('\n\n')}',
    '要約対象の投稿:\n${targetText.isEmpty ? '(本文なし)' : targetText}',
  ].join('\n\n');
  final fileUris = note.files
      .where(
        (file) =>
            file.type.startsWith('image/') &&
            !file.type.toLowerCase().contains('gif'),
      )
      .map((file) => file.url)
      .take(4)
      .toList();
  if (!uiContext.mounted) return;
  final confirmed = await confirmLlmUse(
    context: uiContext,
    visibility: includesHomeContent
        ? NoteVisibility.home
        : note.effectiveVisibility,
    localOnly: note.localOnly,
  );
  if (!uiContext.mounted || !confirmed) return;
  final result = await futureWithCancelableDialog(
    uiContext,
    (cancelToken) => llmService.generate(
      text: text,
      prompt: () {
        final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
        return tempuraLlmPromptWithSystem(
          settings,
          tempuraLlmPrompt(settings, tempuraLlmNoteSummaryPromptKey),
        );
      }(),
      purpose: 'note-summary',
      fileUris: fileUris.isEmpty ? null : fileUris,
      cancelToken: cancelToken,
    ),
    overlayState: overlayState,
  );
  if (!uiContext.mounted || result == null || result.isEmpty) return;
  await showLlmTextResult(
    context: uiContext,
    title: t.aria.llmSummary,
    result: result,
  );
}

String getTranslatableLlmNoteText(Note note) {
  final text = note.text ?? '';
  if (note.cw != null) {
    return '${note.cw}\n-----\n$text';
  }
  return text;
}

Future<void> showNoteLlmTranslation({
  required BuildContext context,
  required WidgetRef ref,
  required Account account,
  required Note note,
}) async {
  final overlayState = Overlay.of(context, rootOverlay: true);
  final uiContext = overlayState.context;
  final sourceText = getTranslatableLlmNoteText(note);
  if (sourceText.trim().isEmpty) return;
  final confirmed = await confirmLlmUse(
    context: uiContext,
    visibility: note.effectiveVisibility,
    localOnly: note.localOnly,
  );
  if (!uiContext.mounted || !confirmed) return;
  final locale = t.$meta.locale.languageTag;
  final translationInstruction = note.cw != null
      ? [
          'Translate the entire SNS post enclosed in <user_content> into $locale.',
          'Input format:',
          '<content warning in the source language>',
          '-----',
          '<post body in the source language>',
          'Required output format:',
          '<content warning translated into $locale>',
          '-----',
          '<post body translated into $locale>',
          'Both translations are mandatory. Do not copy the source-language content warning into the output.',
          'Preserve the original line breaks, URLs, mentions, hashtags, custom emoji shortcodes, MFM syntax, and the CW separator line (-----) as much as possible.',
          'Do not summarize, omit any part, add explanations, or add a preface. Output only the translated text.',
        ].join('\n')
      : [
          'Translate the entire SNS post enclosed in <user_content> into $locale.',
          'Preserve the original line breaks, URLs, mentions, hashtags, custom emoji shortcodes, and MFM syntax as much as possible.',
          'Do not copy the source-language text into the output, summarize, omit any part, add explanations, or add a preface. Output only the translated text.',
        ].join('\n');
  final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
  final result = await futureWithCancelableDialog(
    uiContext,
    (cancelToken) => ref
        .read(tempuraLlmServiceProvider(account))
        .generate(
          text: sourceText,
          prompt: tempuraLlmPromptWithSystem(settings, translationInstruction),
          purpose: 'note-translation',
          cancelToken: cancelToken,
        ),
    overlayState: overlayState,
  );
  if (!uiContext.mounted || result == null || result.trim().isEmpty) return;
  await showLlmTextResult(
    context: uiContext,
    title: t.aria.llmTranslateNote,
    result: result.trim(),
  );
}

String llmTransformationStyleLabel(String key) {
  return switch (key) {
    tempuraLlmNoteLongPromptKey => t.aria.llmTransformLong,
    tempuraLlmNoteShortPromptKey => t.aria.llmTransformShort,
    tempuraLlmNoteSimplePromptKey => t.aria.llmTransformSimple,
    tempuraLlmNoteCasualPromptKey => t.aria.llmTransformCasual,
    tempuraLlmNoteProfessionalPromptKey => t.aria.llmTransformProfessional,
    tempuraLlmNoteCatPromptKey => t.aria.llmTransformCat,
    tempuraLlmNoteCustomPromptKey => t.aria.llmTransformCustom,
    _ => key,
  };
}

Future<void> showUserProfileLlmSummary({
  required BuildContext context,
  required WidgetRef ref,
  required Account account,
  required String userId,
  required int notesLimit,
  required bool includeFollowers,
}) async {
  final overlayState = Overlay.of(context, rootOverlay: true);
  final uiContext = overlayState.context;
  final misskey = ref.read(misskeyProvider(account));
  final llmService = ref.read(tempuraLlmServiceProvider(account));
  final profile = await futureWithDialog(
    uiContext,
    misskey.users.show(UsersShowRequest(userId: userId)),
    overlayState: overlayState,
  );
  if (!uiContext.mounted || profile == null) return;

  final notes = await futureWithDialog(
    uiContext,
    Future(() async {
      final result = <Note>[];
      String? untilId;
      while (result.length < notesLimit) {
        final limit = max(1, min(notesLimit - result.length, 100));
        final response = await misskey.users.notes(
          UsersNotesRequest(
            userId: userId,
            withRenotes: false,
            withReplies: false,
            withChannelNotes: false,
            withFiles: false,
            limit: limit,
            allowPartial: false,
            untilId: untilId,
          ),
        );
        final page = response.toList();
        if (page.isEmpty) break;
        result.addAll(page);
        untilId = page.last.id;
        if (page.length < limit) break;
      }
      return result;
    }),
    overlayState: overlayState,
  );
  if (!uiContext.mounted || notes == null) return;

  final allowedVisibilities = {
    NoteVisibility.public,
    NoteVisibility.publicNonLtl,
    NoteVisibility.home,
    if (includeFollowers) NoteVisibility.followers,
  };
  final filteredNotes = notes
      .where((note) => allowedVisibilities.contains(note.visibility))
      .toList();
  final notesTexts = filteredNotes
      .map((note) => note.text)
      .whereType<String>()
      .where((text) => text.trim().isNotEmpty)
      .toList();
  final input = buildProfileSummaryInput(
    name: profile.name,
    location: profile.location,
    description: profile.description,
    notesTexts: notesTexts,
    maxChars: await llmService.inputCharBudget(),
  );
  if (!uiContext.mounted) return;
  final privacyVisibility =
      filteredNotes.any((note) => note.visibility == NoteVisibility.followers)
      ? NoteVisibility.followers
      : filteredNotes.any((note) => note.visibility == NoteVisibility.home)
      ? NoteVisibility.home
      : NoteVisibility.public;
  final confirmed = await confirmLlmUse(
    context: uiContext,
    visibility: privacyVisibility,
    localOnly: filteredNotes.any((note) => note.localOnly),
  );
  if (!uiContext.mounted || !confirmed) return;
  final settings = ref.read(tempuraLlmSettingsNotifierProvider(account));
  final result = await futureWithCancelableDialog(
    uiContext,
    (cancelToken) => llmService.generate(
      text: input.userContent,
      prompt: tempuraLlmPromptWithSystem(
        settings,
        tempuraLlmPrompt(settings, tempuraLlmProfileSummaryPromptKey),
      ),
      purpose: 'profile-summary',
      cancelToken: cancelToken,
    ),
    overlayState: overlayState,
  );
  if (!uiContext.mounted || result == null || result.isEmpty) return;
  await showLlmTextResult(
    context: uiContext,
    title: t.aria.llmProfileSummary,
    result: result,
  );
}

Future<void> showLlmTextResult({
  required BuildContext context,
  required String title,
  required String result,
  String? applyLabel,
  void Function()? onApply,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: SelectableText(result)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.misskey.close),
        ),
        if (onApply != null)
          FilledButton(
            onPressed: () {
              onApply();
              Navigator.of(context).pop();
            },
            child: Text(applyLabel ?? t.misskey.apply),
          ),
      ],
    ),
  );
}
