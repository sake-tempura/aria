import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;
import 'package:uuid/uuid.dart';

import '../../constant/max_content_width.dart';
import '../../extension/note_extension.dart';
import '../../extension/note_visibility_extension.dart';
import '../../extension/text_style_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/general_settings.dart';
import '../../model/sound_settings.dart';
import '../../model/tempura/llm_settings.dart';
import '../../provider/account_settings_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/meta_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/api/note_state_provider.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../provider/llm/llm_settings_notifier_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../provider/misskey_sfx_notifier_provider.dart';
import '../../provider/notes_notifier_provider.dart';
import '../../provider/post_notifier_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../provider/tempura_capabilities_provider.dart';
import '../../util/copy_text.dart';
import '../../util/future_with_dialog.dart';
import '../../util/launch_url.dart';
import '../../util/llm.dart';
import '../../util/note_footer_actions.dart';
import '../../util/note_visibility_policy.dart';
import '../../util/role_permissions.dart';
import '../../util/show_toast.dart';
import '../dialog/clip_dialog.dart';
import '../dialog/confirmation_dialog.dart';
import '../dialog/delete_and_edit_dialog.dart';
import '../dialog/post_confirmation_dialog.dart';
import '../dialog/reaction_confirmation_dialog.dart';
import '../dialog/text_field_dialog.dart';
import 'emoji_picker.dart';
import 'note_sheet.dart';
import 'reaction_users_sheet.dart';
import 'renote_sheet.dart';
import 'renote_users_sheet.dart';
import 'translated_note_sheet.dart';

class const NoteFooter({
  super.key,
  required final Account account,
  required final Note note,
  required final Note appearNote,
  final String? clipId,
  final String? antennaId,
  final bool disableHeader = false,
  final void Function()? focusPostForm,
  final GlobalKey? listViewKey,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (
      noteFooterActions,
      showQuoteButton,
      directRenote,
      showLikeButton,
      showClipButton,
      showTranslateButton,
      scale,
    ) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (
          settings.noteFooterActions,
          settings.showQuoteButtonInNoteFooter,
          settings.directRenote,
          settings.showLikeButtonInNoteFooter,
          settings.showClipButtonInNoteFooter,
          settings.showTranslateButtonInNoteFooter,
          settings.noteFooterScale,
        ),
      ),
    );
    final footerActions = getEffectiveNoteFooterActionsFor(
      noteFooterActions: noteFooterActions,
      showQuoteButton: showQuoteButton,
      showLikeButton: showLikeButton,
      showClipButton: showClipButton,
      showTranslateButton: showTranslateButton,
    );
    final isMyNote =
        appearNote.user.username == account.username &&
        appearNote.user.host == null;
    final canRenote = switch (appearNote.effectiveVisibility) {
      NoteVisibility.public ||
      NoteVisibility.publicNonLtl ||
      NoteVisibility.home => true,
      NoteVisibility.followers => isMyNote,
      _ => false,
    };
    final menuActions = footerActions.where(isNoteFooterMenuAction).toList();
    final needsOwnership = menuActions.any(noteFooterMenuActionNeedsOwnership);
    final needsCapabilities = menuActions.any(
      (action) =>
          action == NoteFooterAction.summarizeNote ||
          action == NoteFooterAction.llmTranslateNote ||
          action == NoteFooterAction.makePrivate,
    );
    final i = needsOwnership
        ? ref.watch(iNotifierProvider(account)).value
        : null;
    final capabilities = needsCapabilities
        ? ref.watch(tempuraCapabilitiesProvider(account)).value
        : null;
    final llmSettings =
        menuActions.contains(NoteFooterAction.summarizeNote) ||
            menuActions.contains(NoteFooterAction.llmTranslateNote)
        ? ref.watch(tempuraLlmSettingsNotifierProvider(account))
        : null;
    final signedIn = !account.isGuest;
    final isMyNoteById = signedIn && appearNote.userId == i?.id;
    final canUseLlm =
        signedIn && canUseLlmMode(llmSettings?.mode, capabilities);
    final canUseMakePrivate =
        (capabilities?.makePrivate ?? false) &&
        canUseAdministratorBypassedRolePolicy(
          i,
          i?.policies?.canUseMakePrivate,
        );
    final visibleFooterActions = <NoteFooterAction>[];
    for (final action in footerActions) {
      if (action == NoteFooterAction.quote && !canRenote) continue;
      if (action == NoteFooterAction.like &&
          (!showLikeButton ||
              appearNote.reactionAcceptance == ReactionAcceptance.likeOnly ||
              appearNote.myReaction != null)) {
        continue;
      }
      if (isNoteFooterMenuAction(action) &&
          !isNoteFooterMenuActionAvailable(
            action: action,
            note: appearNote,
            signedIn: signedIn,
            isMyNote: isMyNoteById,
            canUseLlm: canUseLlm,
            canUseMakePrivate: canUseMakePrivate,
            remoteUrl: appearNote.url ?? appearNote.uri,
          )) {
        continue;
      }
      visibleFooterActions.add(action);
    }
    final theme = Theme.of(context);
    final defaultTextStyle = DefaultTextStyle.of(context).style;
    final opacity = defaultTextStyle.color?.a ?? 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final widthFactor = maxContentWidth / constraints.maxWidth;
        final style = defaultTextStyle.apply(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6 * opacity),
          fontSizeFactor: scale * widthFactor,
        );
        return IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface.withValues(
                alpha: 0.8 * opacity,
              ),
              iconSize: style.lineHeight,
              minimumSize: Size.fromRadius(style.fontSize!),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.all(8.0 * widthFactor),
            ),
          ),
          child: FittedBox(
            child: SizedBox(
              width: maxContentWidth,
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                children: [
                  for (final action in visibleFooterActions)
                    switch (action) {
                      NoteFooterAction.reply => _ReplyButton(
                        account: account,
                        note: appearNote,
                        focusPostForm: focusPostForm,
                        style: style,
                      ),
                      NoteFooterAction.renote =>
                        canRenote
                            ? _RenoteButton(
                                account: account,
                                note: appearNote,
                                myRenotingNoteId:
                                    note.isRenote &&
                                        note.user.username ==
                                            account.username &&
                                        note.user.host == null
                                    ? note.id
                                    : null,
                                quoteFooterActionEnabled: footerActions
                                    .contains(NoteFooterAction.quote),
                                directRenote: directRenote,
                                focusPostForm: focusPostForm,
                                style: style,
                              )
                            : IconButton(
                                tooltip: t.misskey.cantRenote,
                                onPressed: null,
                                icon: const Icon(Icons.block),
                              ),
                      NoteFooterAction.like =>
                        showLikeButton &&
                                appearNote.reactionAcceptance !=
                                    ReactionAcceptance.likeOnly &&
                                appearNote.myReaction == null
                            ? _LikeButton(
                                account: account,
                                note: appearNote,
                                listViewKey: listViewKey,
                              )
                            : const SizedBox.shrink(),
                      NoteFooterAction.reaction =>
                        appearNote.myReaction == null ||
                                appearNote.myReactions != null
                            ? _AddReactionButton(
                                account: account,
                                note: appearNote,
                                style: style,
                                listViewKey: listViewKey,
                              )
                            : _RemoveReactionButton(
                                account: account,
                                note: appearNote,
                                style: style,
                                listViewKey: listViewKey,
                              ),
                      NoteFooterAction.clip => _ClipButton(
                        account: account,
                        note: appearNote,
                        clipId: clipId,
                      ),
                      NoteFooterAction.menu => _MenuButton(
                        account: account,
                        note: note,
                        clipId: clipId,
                        antennaId: antennaId,
                        disableHeader: disableHeader,
                        focusPostForm: focusPostForm,
                      ),
                      NoteFooterAction.quote =>
                        canRenote
                            ? _QuoteButton(
                                account: account,
                                note: appearNote,
                                focusPostForm: focusPostForm,
                              )
                            : const SizedBox.shrink(),
                      NoteFooterAction.translate => _TranslateButton(
                        account: account,
                        note: appearNote,
                      ),
                      _ => _NoteFooterMenuActionButton(
                        account: account,
                        note: appearNote,
                        action: action,
                      ),
                    },
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class const _ReplyButton({
  required final Account account,
  required final Note note,
  required final void Function()? focusPostForm,
  required final TextStyle? style,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showRepliesCount = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => settings.showRepliesCount,
      ),
    );

    return IconButton(
      tooltip: t.misskey.reply,
      onPressed: !account.isGuest
          ? () {
              if (note.id.isEmpty) return;
              ref.read(postNotifierProvider(account).notifier).setReply(note);
              if (focusPostForm case final focusPostForm?) {
                focusPostForm();
              } else {
                context.push('/$account/post');
              }
            }
          : null,
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.reply),
          if (showRepliesCount && note.repliesCount > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Text(
                NumberFormat().format(note.repliesCount),
                style: style,
              ),
            ),
        ],
      ),
    );
  }
}

class const _RenoteButton({
  required final Account account,
  required final Note note,
  required final String? myRenotingNoteId,
  required final bool quoteFooterActionEnabled,
  required final bool directRenote,
  required final void Function()? focusPostForm,
  required final TextStyle? style,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showRenotesCount = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => settings.showRenotesCount,
      ),
    );
    final myRenotingNoteId = useState(this.myRenotingNoteId);
    final isRenoted =
        myRenotingNoteId.value != null || (note.isRenoted ?? false);
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );

    return GestureDetector(
      onLongPress: note.renoteCount > 0
          ? () {
              if (note.id.isEmpty) return;
              HapticFeedback.lightImpact();
              showModalBottomSheet<void>(
                context: context,
                builder: (context) =>
                    RenoteUsersSheet(account: account, noteId: note.id),
                isScrollControlled: true,
              );
            }
          : null,
      child: IconButton(
        tooltip: note.renoteCount <= 0 ? t.misskey.renote : null,
        onPressed: !account.isGuest
            ? () async {
                if (note.id.isEmpty) return;
                if (isRenoted) {
                  final unrenote = await showModalBottomSheet<bool>(
                    context: context,
                    builder: (context) => ListView(
                      shrinkWrap: true,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.repeat_rounded),
                          title: Text(t.misskey.renote),
                          onTap: () => context.pop(false),
                        ),
                        ListTile(
                          leading: const Icon(Icons.delete),
                          title: Text(t.misskey.unrenote),
                          onTap: () => context.pop(true),
                          iconColor: colors.error,
                          textColor: colors.error,
                        ),
                      ],
                    ),
                  );
                  if (!context.mounted) return;
                  if (unrenote == null) return;
                  if (unrenote) {
                    if (myRenotingNoteId.value case final noteId?) {
                      final result = await futureWithDialog(
                        context,
                        ref
                            .read(notesNotifierProvider(account).notifier)
                            .delete(noteId)
                            .then((_) => true),
                      );
                      if (!context.mounted) return;
                      if (result != null) {
                        myRenotingNoteId.value = null;
                      }
                      return;
                    } else {
                      final result = await futureWithDialog(
                        context,
                        ref
                            .read(misskeyProvider(account))
                            .notes
                            .unrenote(NotesUnrenoteRequest(noteId: note.id))
                            .then((_) => true),
                      );
                      if (!context.mounted) return;
                      if (result != null) {
                        ref
                            .read(notesNotifierProvider(account).notifier)
                            .add(note.copyWith(isRenoted: false));
                      }
                      return;
                    }
                  }
                }
                if (directRenote && quoteFooterActionEnabled) {
                  final accountSettings = ref.read(
                    accountSettingsNotifierProvider(account),
                  );
                  final i = ref.read(iNotifierProvider(account)).value;
                  if (!canCreateNoteWithPolicy(i)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t.aria.noteCreationNotAllowed)),
                    );
                    return;
                  }
                  final channel = note.channel;
                  final renoteToChannel =
                      channel != null && !channel.allowRenoteToExternal;
                  var inputVisibility = accountSettings.rememberRenoteVisibility
                      ? accountSettings.renoteVisibility
                      : accountSettings.defaultRenoteVisibility;
                  if ((i?.isSilenced ?? false) ||
                      (channel?.isSensitive ?? false)) {
                    inputVisibility = NoteVisibility.min(
                      inputVisibility,
                      NoteVisibility.home,
                    );
                  }
                  final visibility = resolveNoteVisibilityForCreate(
                    visibility: inputVisibility,
                    policies: i?.policies,
                    renoteVisibility: note.effectiveVisibility,
                  );
                  final localOnly =
                      note.localOnly ||
                      (accountSettings.rememberRenoteVisibility
                          ? accountSettings.renoteLocalOnly
                          : accountSettings.defaultRenoteLocalOnly);
                  final request = renoteToChannel
                      ? NotesCreateRequest(
                          renoteId: note.id,
                          channelId: channel.id,
                        )
                      : NotesCreateRequest(
                          renoteId: note.id,
                          visibility: visibility,
                          localOnly: localOnly,
                        );
                  if (ref
                      .read(generalSettingsNotifierProvider)
                      .confirmBeforeRenote) {
                    final confirmed = await confirmPost(
                      ref,
                      account,
                      NoteDraft(
                        id: '',
                        createdAt: DateTime.now(),
                        userId: '',
                        user: const UserLite(id: '', username: ''),
                        renoteId: note.id,
                        visibility: renoteToChannel ? null : visibility,
                        localOnly: renoteToChannel ? null : localOnly,
                        channelId: renoteToChannel ? channel.id : null,
                        channel: renoteToChannel ? channel : null,
                      ),
                    );
                    if (!confirmed) return;
                  }
                  if (!context.mounted) return;
                  final result = await futureWithDialog(
                    context,
                    ref.read(misskeyProvider(account)).notes.create(request),
                    message: renoteToChannel
                        ? t.misskey.renotedToX(name: channel.name)
                        : t.misskey.renoted,
                  );
                  if (result != null) {
                    ref
                        .read(notesNotifierProvider(account).notifier)
                        .add(result);
                    myRenotingNoteId.value = result.id;
                  }
                } else {
                  final action = await showModalBottomSheet<String>(
                    context: context,
                    builder: (context) => ListView(
                      shrinkWrap: true,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.repeat_rounded),
                          title: Text(t.misskey.renote),
                          onTap: () => context.pop('renote'),
                        ),
                        ListTile(
                          leading: const Icon(Icons.format_quote),
                          title: Text(t.misskey.quote),
                          onTap: () => context.pop('quote'),
                        ),
                      ],
                    ),
                  );
                  if (!context.mounted || action == null) return;
                  if (action == 'quote') {
                    unawaited(
                      ref
                          .read(postNotifierProvider(account).notifier)
                          .setRenote(note),
                    );
                    if (focusPostForm case final focusPostForm?) {
                      focusPostForm();
                    } else {
                      await context.push('/$account/post');
                    }
                  } else {
                    final result = await showModalBottomSheet<Note>(
                      context: context,
                      builder: (context) =>
                          RenoteSheet(account: account, note: note),
                      clipBehavior: Clip.hardEdge,
                    );
                    if (result != null) {
                      myRenotingNoteId.value = result.id;
                    }
                  }
                }
              }
            : null,
        icon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.repeat_rounded, color: isRenoted ? colors.renote : null),
            if (showRenotesCount && note.renoteCount > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  NumberFormat().format(note.renoteCount),
                  style: style?.apply(
                    color: myRenotingNoteId.value != null
                        ? colors.renote.withValues(alpha: 0.6)
                        : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _QuoteButton({
  required final Account account,
  required final Note note,
  required final void Function()? focusPostForm,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: t.misskey.quote,
      onPressed: !account.isGuest
          ? () {
              if (note.id.isEmpty) return;
              ref.read(postNotifierProvider(account).notifier).setRenote(note);
              if (focusPostForm case final focusPostForm?) {
                focusPostForm();
              } else {
                context.push('/$account/post');
              }
            }
          : null,
      icon: const Icon(Icons.format_quote_outlined),
    );
  }
}

class const _LikeButton({
  required final Account account,
  required final Note note,
  required final GlobalKey? listViewKey,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;

    return IconButton(
      tooltip: t.misskey.like,
      onPressed: !account.isGuest
          ? () async {
              if (note.id.isEmpty) return;
              if (!canAddReactionWithPolicy(i, note)) {
                showReactionLimitMessage(ref.context, i);
                return;
              }
              final defaultReaction = ref
                  .read(accountSettingsNotifierProvider(account))
                  .defaultReaction;
              final emoji = defaultReaction ?? '❤';
              final settings = ref.read(generalSettingsNotifierProvider);
              if (settings.confirmBeforeLike) {
                final confirmed = await confirmReaction(
                  ref.context,
                  account: account,
                  emoji: emoji,
                  note: note,
                );
                if (!confirmed) return;
              }
              final context = ref.context.mounted
                  ? ref.context
                  : listViewKey?.currentContext;
              if (context == null || !context.mounted) return;
              ref
                  .read(
                    misskeySfxNotifierProvider(OperationType.reaction).notifier,
                  )
                  .play()
                  .ignore();
              await futureWithDialog(
                context,
                ref
                    .read(notesNotifierProvider(account).notifier)
                    .react(note.id, emoji),
                overlay: false,
              );
            }
          : null,
      icon: const Icon(Icons.favorite_border),
    );
  }
}

class const _AddReactionButton({
  required final Account account,
  required final Note note,
  required final TextStyle? style,
  required final GlobalKey? listViewKey,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    final (showReactionsCount, hideReactionUsers) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (settings.showReactionsCount, settings.hideReactionUsers),
      ),
    );

    return GestureDetector(
      onLongPress: (note.reactionCount ?? 0) > 0
          ? hideReactionUsers
                ? () {}
                : () {
                    if (note.id.isEmpty) return;
                    HapticFeedback.lightImpact();
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (context) => ReactionUsersSheet(
                        account: account,
                        noteId: note.id,
                        initialReaction: note.reactions.entries
                            .fold<(String?, int)>(
                              (null, 0),
                              (acc, e) =>
                                  acc.$2 < e.value ? (e.key, e.value) : acc,
                            )
                            .$1,
                      ),
                      clipBehavior: Clip.antiAlias,
                      isScrollControlled: true,
                    );
                  }
          : null,
      child: IconButton(
        tooltip: (note.reactionCount ?? 0) <= 0
            ? note.reactionAcceptance == ReactionAcceptance.likeOnly
                  ? t.misskey.like
                  : t.misskey.reaction
            : null,
        onPressed: !account.isGuest
            ? () async {
                if (note.id.isEmpty) return;
                if (!canAddReactionWithPolicy(i, note)) {
                  showReactionLimitMessage(ref.context, i);
                  return;
                }
                final settings = ref.read(generalSettingsNotifierProvider);
                final confirmBeforeReact =
                    note.reactionAcceptance == ReactionAcceptance.likeOnly
                    ? settings.confirmBeforeLike
                    : settings.confirmBeforeReact;
                final notifier = ref.read(
                  notesNotifierProvider(account).notifier,
                );
                final emoji =
                    note.reactionAcceptance == ReactionAcceptance.likeOnly
                    ? '❤'
                    : await pickEmoji(
                        ref,
                        account,
                        reaction: true,
                        targetNote: note,
                      );
                final context = ref.context.mounted
                    ? ref.context
                    : listViewKey?.currentContext;
                if (context == null || !context.mounted) return;
                if (emoji != null) {
                  if (confirmBeforeReact) {
                    final confirmed = await confirmReaction(
                      context,
                      account: account,
                      emoji: emoji,
                      note: note,
                    );
                    if (!confirmed) return;
                  }
                  if (!context.mounted) return;
                  ref
                      .read(
                        misskeySfxNotifierProvider(OperationType.reaction)
                            .notifier,
                      )
                      .play()
                      .ignore();
                  await futureWithDialog(
                    context,
                    notifier.react(note.id, emoji),
                    overlay: false,
                  );
                }
              }
            : null,
        icon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note.reactionAcceptance == ReactionAcceptance.likeOnly)
              const Icon(Icons.favorite_border)
            else
              const Icon(Icons.add),
            if ((note.reactionAcceptance == ReactionAcceptance.likeOnly ||
                    showReactionsCount) &&
                (note.reactionCount ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  NumberFormat().format(note.reactionCount),
                  style: style,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _RemoveReactionButton({
  required final Account account,
  required final Note note,
  required final TextStyle? style,
  required final GlobalKey? listViewKey,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (showReactionsCount, hideReactionUsers) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (settings.showReactionsCount, settings.hideReactionUsers),
      ),
    );
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );

    return GestureDetector(
      onLongPress: hideReactionUsers
          ? () {}
          : () {
              if (note.id.isEmpty) return;
              HapticFeedback.lightImpact();
              showModalBottomSheet<void>(
                context: context,
                builder: (context) => ReactionUsersSheet(
                  account: account,
                  noteId: note.id,
                  initialReaction: note.reactions.entries.fold<(String?, int)>((
                    null,
                    0,
                  ), (acc, e) => acc.$2 < e.value ? (e.key, e.value) : acc).$1,
                ),
                clipBehavior: Clip.antiAlias,
                isScrollControlled: true,
              );
            },
      child: IconButton(
        onPressed: () async {
          if (note.id.isEmpty) return;
          final confirmed = await confirm(
            ref.context,
            message: t.misskey.cancelReactionConfirm,
          );
          if (!confirmed) return;
          final context = ref.context.mounted
              ? ref.context
              : listViewKey?.currentContext;
          if (context == null || !context.mounted) return;
          await futureWithDialog(
            context,
            ref.read(notesNotifierProvider(account).notifier).unreact(note.id),
            overlay: false,
          );
        },
        icon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note.reactionAcceptance == ReactionAcceptance.likeOnly)
              Icon(Icons.favorite, color: colors.love)
            else
              Icon(Icons.remove, color: colors.accent),
            if ((note.reactionAcceptance == ReactionAcceptance.likeOnly ||
                    showReactionsCount) &&
                (note.reactionCount ?? 0) > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(
                  NumberFormat().format(note.reactionCount),
                  style: style,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _ClipButton({
  required final Account account,
  required final Note note,
  required final String? clipId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: t.misskey.clip,
      onPressed: !account.isGuest
          ? () {
              if (note.id.isEmpty) return;
              showDialog<void>(
                context: context,
                builder: (context) => ClipDialog(
                  account: account,
                  noteId: note.id,
                  clipId: clipId,
                ),
              );
            }
          : null,
      icon: const Icon(Icons.attach_file),
    );
  }
}

class const _TranslateButton({
  required final Account account,
  required final Note note,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    final meta = ref.watch(metaNotifierProvider(account.host)).value;

    return IconButton(
      tooltip: t.misskey.translate,
      onPressed: () {
        if (note.id.isEmpty) return;
        if ((i?.policies?.canUseTranslator ?? false) &&
            (meta?.translatorAvailable ?? false)) {
          showModalBottomSheet<void>(
            context: context,
            builder: (context) =>
                TranslatedNoteSheet(account: account, note: note),
            clipBehavior: Clip.antiAlias,
            scrollControlDisabledMaxHeightRatio: 0.8,
          );
        } else {
          launchUrl(
            ref,
            Uri.https('translate.google.com', '', {
              'text': [note.cw, note.text].nonNulls.join('\n'),
            }),
          );
        }
      },
      icon: const Icon(Icons.translate),
    );
  }
}

class const _MenuButton({
  required final Account account,
  required final Note note,
  required final bool disableHeader,
  required final void Function()? focusPostForm,
  required final String? clipId,
  required final String? antennaId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: t.misskey.menu,
      onPressed: () {
        if (note.id.isEmpty) return;
        showNoteSheet(
          context: context,
          account: account,
          noteId: note.id,
          clipId: clipId,
          antennaId: antennaId,
          disableHeader: disableHeader,
        );
      },
      icon: const Icon(Icons.more_horiz),
    );
  }
}

class const _NoteFooterMenuActionButton({
  required final Account account,
  required final Note note,
  required final NoteFooterAction action,
}) extends ConsumerWidget {
  Future<void> _reportAbuse(BuildContext context, WidgetRef ref) async {
    final serverUrl = ref.read(serverUrlNotifierProvider(account.host));
    final localUrl = serverUrl.replace(pathSegments: ['notes', note.id]);
    final remoteUrl = note.url ?? note.uri;
    final userAcct = [
      '@${note.user.username}',
      if (note.user.host case final host?) '@$host',
    ].join();
    final comment = await showTextFieldDialog(
      context,
      title: Text(t.misskey.reportAbuseOf(name: userAcct)),
      initialText: [
        if (remoteUrl != null) 'Note: $remoteUrl',
        'Local Note: $localUrl',
        '-----',
        '',
      ].join('\n'),
      decoration: InputDecoration(
        helperText: t.misskey.fillAbuseReportDescription,
      ),
      maxLines: null,
    );
    if (!context.mounted || comment == null) return;
    final confirmed = await confirm(
      context,
      title: Text(t.misskey.reportAbuseOf(name: userAcct)),
      message: comment,
      okText: t.misskey.reportAbuse,
    );
    if (!context.mounted || !confirmed) return;
    await futureWithDialog(
      context,
      ref
          .read(misskeyProvider(account))
          .users
          .reportAbuse(
            UsersReportAbuseRequest(userId: note.userId, comment: comment),
          ),
    );
  }

  Future<void> _deleteWithFiles(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirm(
      context,
      message: t.aria.deleteWithFilesConfirm,
    );
    if (!context.mounted || !confirmed) return;
    final misskey = ref.read(misskeyProvider(account));
    final notesNotifier = ref.read(notesNotifierProvider(account).notifier);
    await futureWithDialog(
      context,
      notesNotifier.delete(note.id).then((_) async {
        await Future.wait(
          note.files.map(
            (file) => misskey.drive.files.delete(
              DriveFilesDeleteRequest(fileId: file.id),
            ),
          ),
        );
      }),
    );
  }

  Future<void> _perform(BuildContext context, WidgetRef ref) async {
    if (note.id.isEmpty) return;
    final serverUrl = ref.read(serverUrlNotifierProvider(account.host));
    final localUrl = serverUrl.replace(pathSegments: ['notes', note.id]);
    switch (action) {
      case NoteFooterAction.details:
        await context.push('/$account/notes/${note.id}');
      case NoteFooterAction.copyContent:
        await copyToClipboard(context, note.text ?? '');
      case NoteFooterAction.copyLink:
        await copyToClipboard(context, localUrl.toString());
      case NoteFooterAction.copyRemoteLink:
        final remoteUrl = note.url ?? note.uri;
        if (remoteUrl != null) {
          await copyToClipboard(context, remoteUrl.toString());
        }
      case NoteFooterAction.showOnRemote:
        final remoteUrl = note.url ?? note.uri;
        if (remoteUrl != null) {
          unawaited(launchUrl(ref, remoteUrl));
        }
      case NoteFooterAction.embed:
        final embedUrl = serverUrl.replace(
          pathSegments: ['embed', 'notes', note.id],
        );
        final embedScriptUrl = serverUrl.replace(pathSegments: ['embed.js']);
        await copyToClipboard(
          context,
          '<iframe src="$embedUrl" data-misskey-embed-id="v1_${const Uuid().v4()}" loading="lazy" referrerpolicy="strict-origin-when-cross-origin" style="border: none; width: 100%; max-width: 500px; height: 300px; color-scheme: light dark;"></iframe>\n'
          '<script defer src="$embedScriptUrl"></script>',
        );
      case NoteFooterAction.summarizeNote:
        await showNoteLlmSummary(
          context: context,
          ref: ref,
          account: account,
          note: note,
        );
      case NoteFooterAction.llmTranslateNote:
        await showNoteLlmTranslation(
          context: context,
          ref: ref,
          account: account,
          note: note,
        );
      case NoteFooterAction.favorite:
        final notifier = ref.read(
          noteStateNotifierProvider(account, note.id).notifier,
        );
        final favorited = await futureWithDialog(context, () async {
          final noteState = await ref
              .read(misskeyProvider(account))
              .notes
              .state(NotesStateRequest(noteId: note.id));
          if (noteState.isFavorited) {
            await notifier.unfavorite();
          } else {
            await notifier.favorite();
          }
          return noteState.isFavorited;
        }());
        if (!context.mounted || favorited == null) return;
        showToast(
          context: context,
          message: favorited ? t.aria.unfavorited : t.misskey.favorited,
        );
      case NoteFooterAction.muteThread:
        final notifier = ref.read(
          noteStateNotifierProvider(account, note.id).notifier,
        );
        await futureWithDialog(context, () async {
          final noteState = await ref
              .read(misskeyProvider(account))
              .notes
              .state(NotesStateRequest(noteId: note.id));
          if (noteState.isMutedThread) {
            await notifier.unmuteThread();
          } else {
            await notifier.muteThread();
          }
        }());
      case NoteFooterAction.pin:
        final pinned =
            ref
                .read(iNotifierProvider(account))
                .value
                ?.pinnedNoteIds
                ?.contains(note.id) ??
            false;
        await futureWithDialog(
          context,
          pinned
              ? ref.read(iNotifierProvider(account).notifier).unpin(note.id)
              : ref.read(iNotifierProvider(account).notifier).pin(note.id),
        );
      case NoteFooterAction.reportAbuse:
        await _reportAbuse(context, ref);
      case NoteFooterAction.deleteAndEdit:
        await showDialog<void>(
          context: context,
          builder: (context) =>
              DeleteAndEditDialog(account: account, note: note),
        );
      case NoteFooterAction.makePrivate:
        final confirmed = await confirm(
          context,
          message: t.aria.makePrivateConfirm,
        );
        if (!context.mounted || !confirmed) return;
        await futureWithDialog(
          context,
          ref
              .read(misskeyProvider(account))
              .notes
              .makePrivate(NotesMakePrivateRequest(noteId: note.id))
              .then(
                (_) => ref
                    .read(notesNotifierProvider(account).notifier)
                    .show(note.id),
              ),
        );
      case NoteFooterAction.delete:
        final confirmed = await confirm(
          context,
          message: t.misskey.noteDeleteConfirm,
        );
        if (!context.mounted || !confirmed) return;
        await futureWithDialog(
          context,
          ref.read(notesNotifierProvider(account).notifier).delete(note.id),
        );
      case NoteFooterAction.deleteWithFiles:
        await _deleteWithFiles(context, ref);
      case NoteFooterAction.copyNoteId:
        await copyToClipboard(context, note.id);
      case NoteFooterAction.reply ||
          NoteFooterAction.renote ||
          NoteFooterAction.like ||
          NoteFooterAction.reaction ||
          NoteFooterAction.clip ||
          NoteFooterAction.menu ||
          NoteFooterAction.quote ||
          NoteFooterAction.translate:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsOwnership = noteFooterMenuActionNeedsOwnership(action);
    final needsCapabilities =
        action == NoteFooterAction.summarizeNote ||
        action == NoteFooterAction.llmTranslateNote ||
        action == NoteFooterAction.makePrivate;
    final i = needsOwnership
        ? ref.watch(iNotifierProvider(account)).value
        : null;
    final capabilities = needsCapabilities
        ? ref.watch(tempuraCapabilitiesProvider(account)).value
        : null;
    final llmSettings =
        action == NoteFooterAction.summarizeNote ||
            action == NoteFooterAction.llmTranslateNote
        ? ref.watch(tempuraLlmSettingsNotifierProvider(account))
        : null;
    final signedIn = !account.isGuest;
    final isMyNote = signedIn && note.userId == i?.id;
    final canUseLlm =
        signedIn && canUseLlmMode(llmSettings?.mode, capabilities);
    final available = isNoteFooterMenuActionAvailable(
      action: action,
      note: note,
      signedIn: signedIn,
      isMyNote: isMyNote,
      canUseLlm: canUseLlm,
      canUseMakePrivate:
          (capabilities?.makePrivate ?? false) &&
          canUseAdministratorBypassedRolePolicy(
            i,
            i?.policies?.canUseMakePrivate,
          ),
      remoteUrl: note.url ?? note.uri,
    );
    if (!available) return const SizedBox.shrink();

    final noteState = switch (action) {
      NoteFooterAction.favorite || NoteFooterAction.muteThread =>
        ref.watch(noteStateNotifierProvider(account, note.id)).value,
      _ => null,
    };
    final pinned = switch (action) {
      NoteFooterAction.pin => i?.pinnedNoteIds?.contains(note.id) ?? false,
      _ => false,
    };
    final icon = switch (action) {
      NoteFooterAction.favorite =>
        (noteState?.isFavorited ?? false)
            ? Icons.star_outline_rounded
            : Icons.star_rounded,
      NoteFooterAction.muteThread =>
        (noteState?.isMutedThread ?? false)
            ? Icons.comments_disabled_outlined
            : Icons.comments_disabled,
      NoteFooterAction.pin => pinned ? Icons.push_pin : Icons.push_pin_outlined,
      _ => noteFooterActionIcon(action),
    };
    final tooltip = switch (action) {
      NoteFooterAction.favorite when noteState?.isFavorited ?? false =>
        t.misskey.unfavorite,
      NoteFooterAction.muteThread when noteState?.isMutedThread ?? false =>
        t.misskey.unmuteThread,
      NoteFooterAction.pin when pinned => t.misskey.unpin,
      _ => noteFooterActionLabel(action),
    };

    return IconButton(
      tooltip: tooltip,
      onPressed: () => _perform(context, ref),
      icon: Icon(icon),
    );
  }
}
