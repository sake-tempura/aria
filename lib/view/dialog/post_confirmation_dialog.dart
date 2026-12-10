import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/max_content_width.dart';
import '../../extension/community_channel_extension.dart';
import '../../extension/me_detailed_extension.dart';
import '../../extension/note_draft_extension.dart';
import '../../extension/note_visibility_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/channel_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../provider/note_notifier_provider.dart';
import '../../provider/notes_notifier_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/note_visibility_policy.dart';
import '../widget/note_widget.dart';
import '../widget/time_widget.dart';

Future<bool> confirmPost(
  WidgetRef ref,
  Account account,
  NoteDraft draft,
) async {
  var effectiveDraft = draft;
  if (draft.replyId case final replyId?) {
    var reply = ref.read(noteNotifierProvider(account, replyId));
    if (reply == null) {
      reply = await futureWithDialog(
        ref.context,
        ref.read(notesNotifierProvider(account).notifier).show(replyId),
      );
      if (reply == null) {
        return false;
      }
    }
    effectiveDraft = effectiveDraft.copyWith(reply: reply);
  }
  if (draft.renoteId case final renoteId?) {
    var renote = ref.read(noteNotifierProvider(account, renoteId));
    if (renote == null) {
      if (!ref.context.mounted) return false;
      renote = await futureWithDialog(
        ref.context,
        ref.read(notesNotifierProvider(account).notifier).show(renoteId),
      );
      if (renote == null) {
        return false;
      }
    }
    effectiveDraft = effectiveDraft.copyWith(renote: renote);
  }
  if (!ref.context.mounted) {
    return false;
  }
  final result = await showDialog<bool>(
    context: ref.context,
    builder: (context) =>
        PostConfirmationDialog(account: account, draft: effectiveDraft),
  );
  return result ?? false;
}

class const PostConfirmationDialog({
  super.key,
  required final Account account,
  required final NoteDraft draft,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    final channel =
        draft.channel ??
        switch (draft.channelId) {
          final channelId? => ref.watch(
            channelNotifierProvider(
              account,
              channelId,
            ).select((channel) => channel.value?.toNoteChannelInfo()),
          ),
          _ => null,
        };
    final canScheduleNote = i?.canScheduleNote ?? false;
    final hasChannel = draft.channelId != null;
    final inputVisibility = hasChannel
        ? NoteVisibility.public
        : draft.visibility ?? NoteVisibility.public;
    final visibility = resolveNoteVisibilityForCreate(
      visibility: inputVisibility,
      policies: i?.policies,
      hasChannel: hasChannel,
      replyVisibility: draft.reply?.effectiveVisibility,
      renoteVisibility: draft.renote?.effectiveVisibility,
    );
    final note = draft
        .copyWith(
          createdAt: DateTime.now(),
          userId: i?.id ?? draft.userId,
          user: i?.toUserLite() ?? draft.user,
          channel: channel,
          visibility: visibility,
          scheduledAt: canScheduleNote ? draft.scheduledAt : null,
        )
        .toNote();
    final theme = Theme.of(context);
    final colors = ref.watch(misskeyColorsProvider(theme.brightness));

    return Dialog(
      child: Container(
        width: maxContentWidth,
        margin: const EdgeInsets.all(8.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    draft.isRenote ? t.aria.renoteConfirm : t.aria.postConfirm,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              if (draft.scheduledAt case final date? when canScheduleNote)
                Card.filled(
                  color: colors.infoBg,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      spacing: 8.0,
                      children: [
                        const Icon(Icons.schedule),
                        Expanded(
                          child: TimeWidget(
                            time: date,
                            builder: (context, absolute, relative) => Text(
                              t.misskey.scheduleToPostOnX(
                                x: '$absolute ($relative)',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (draft.isRenote)
                NoteWidget(
                  account: account,
                  noteId: draft.renoteId!,
                  showFooter: false,
                  expandLongNote: true,
                  backgroundColor: Colors.transparent,
                )
              else
                NoteWidget(
                  account: account,
                  noteId: '',
                  note: note,
                  showFooter: false,
                  expandLongNote: true,
                  backgroundColor: Colors.transparent,
                ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8.0,
                    children: [
                      ElevatedButton(
                        autofocus: true,
                        onPressed: () => context.pop(true),
                        child: Text(t.misskey.ok),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          foregroundColor: theme.colorScheme.primary,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerLowest,
                        ),
                        onPressed: () => context.pop(false),
                        child: Text(t.misskey.cancel),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
