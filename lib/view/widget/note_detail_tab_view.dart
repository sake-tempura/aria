import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../extension/text_style_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/general_settings.dart';
import '../../provider/api/children_notes_notifier_provider.dart';
import '../../provider/api/endpoints_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/note_quotes_notifier_provider.dart';
import '../../provider/api/reactions_notifier_provider.dart';
import '../../provider/api/renotes_notifier_provider.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../provider/note_notifier_provider.dart';
import 'channel_color_bar_box.dart';
import 'emoji_widget.dart';
import 'note_sub_widget.dart';
import 'pagination_bottom_widget.dart';
import 'user_preview.dart';
import 'user_sheet.dart';

enum _NoteDetailTab { replies, renotes, quotes, reactions }

class const NoteDetailTabView({
  super.key,
  required final Account account,
  required final String noteId,
  required final bool showSubNoteFooter,
  required final double verticalPadding,
  required final double horizontalPadding,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailTab = useState(_NoteDetailTab.replies);
    final activatedTabs = useState(<_NoteDetailTab>{_NoteDetailTab.replies});
    final supportsQuotes =
        ref
            .watch(endpointsNotifierProvider(account.host))
            .value
            ?.contains('notes/quotes') ??
        false;

    Widget buildTabContent(_NoteDetailTab tab, Widget child) {
      return Offstage(offstage: detailTab.value != tab, child: child);
    }

    return Column(
      children: [
        const SizedBox(height: 4.0),
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: horizontalPadding - 4.0,
            end: horizontalPadding,
          ),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_NoteDetailTab>(
              segments: [
                ButtonSegment(
                  value: _NoteDetailTab.replies,
                  icon: const Icon(Icons.reply),
                  label: Text(t.misskey.notification_.types_.reply),
                ),
                ButtonSegment(
                  value: _NoteDetailTab.renotes,
                  icon: const Icon(Icons.repeat),
                  label: Text(t.misskey.notification_.types_.renote),
                ),
                if (supportsQuotes)
                  ButtonSegment(
                    value: _NoteDetailTab.quotes,
                    icon: const Icon(Icons.format_quote),
                    label: Text(t.misskey.notification_.types_.quote),
                  ),
                ButtonSegment(
                  value: _NoteDetailTab.reactions,
                  icon: const Icon(Icons.emoji_emotions_outlined),
                  label: Text(t.misskey.notification_.types_.reaction),
                ),
              ],
              selected: {detailTab.value},
              showSelectedIcon: false,
              onSelectionChanged: (selection) {
                detailTab.value = selection.first;
                activatedTabs.value = {...activatedTabs.value, selection.first};
              },
            ),
          ),
        ),
        const SizedBox(height: 4.0),
        if (activatedTabs.value.contains(_NoteDetailTab.replies))
          buildTabContent(
            _NoteDetailTab.replies,
            _RepliesList(
              account: account,
              noteId: noteId,
              showSubNoteFooter: showSubNoteFooter,
              verticalPadding: verticalPadding,
              horizontalPadding: horizontalPadding,
            ),
          ),
        if (activatedTabs.value.contains(_NoteDetailTab.renotes))
          buildTabContent(
            _NoteDetailTab.renotes,
            _RenotesList(account: account, noteId: noteId),
          ),
        if (activatedTabs.value.contains(_NoteDetailTab.quotes))
          buildTabContent(
            _NoteDetailTab.quotes,
            _QuotesList(
              account: account,
              noteId: noteId,
              showSubNoteFooter: showSubNoteFooter,
              verticalPadding: verticalPadding,
              horizontalPadding: horizontalPadding,
            ),
          ),
        if (activatedTabs.value.contains(_NoteDetailTab.reactions))
          buildTabContent(
            _NoteDetailTab.reactions,
            _ReactionsList(
              account: account,
              noteId: noteId,
              horizontalPadding: horizontalPadding,
            ),
          ),
      ],
    );
  }
}

class const _RepliesList({
  required final Account account,
  required final String noteId,
  required final bool showSubNoteFooter,
  required final double verticalPadding,
  required final double horizontalPadding,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final children = ref.watch(childrenNotesNotifierProvider(account, noteId));
    final theme = Theme.of(context);

    if (children.value?.items case final notes? when notes.isNotEmpty) {
      return ListView.separated(
        padding: EdgeInsets.zero,
        itemBuilder: (context, index) => index < notes.length
            ? ChannelColorBarBox(
                note: notes[index],
                barBottomPadding: showSubNoteFooter
                    ? index == notes.length - 1
                          ? min(verticalPadding, 8.0)
                          : 8.0
                    : 0.0,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: horizontalPadding - 4.0,
                  ),
                  child: ColorBarBox(
                    color: theme.colorScheme.outlineVariant,
                    width: 2.0,
                    barBottomPadding:
                        showSubNoteFooter && index == notes.length - 1
                        ? min(verticalPadding, 8.0)
                        : 0.0,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 6.0),
                      child: NoteSubWidget(
                        account: account,
                        noteId: notes[index].id,
                        showReplies: true,
                        barBottomPadding:
                            showSubNoteFooter && index == notes.length - 1
                            ? min(verticalPadding, 8.0)
                            : null,
                      ),
                    ),
                  ),
                ),
              )
            : PaginationBottomWidget(
                paginationState: children,
                loadMore: () => ref
                    .read(
                      childrenNotesNotifierProvider(account, noteId).notifier,
                    )
                    .loadMore(skipError: true),
              ),
        separatorBuilder: (context, index) => index < notes.length - 1
            ? Container(
                margin: EdgeInsetsDirectional.only(
                  start: horizontalPadding - 4.0,
                ),
                decoration: BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(
                      color: theme.colorScheme.outlineVariant,
                      width: 2.0,
                    ),
                  ),
                ),
                height: showSubNoteFooter ? 4.0 : 12.0,
              )
            : const SizedBox.shrink(),
        itemCount: notes.length + 1,
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
      );
    }

    return PaginationBottomWidget(
      paginationState: children,
      loadMore: () => ref
          .read(childrenNotesNotifierProvider(account, noteId).notifier)
          .loadMore(skipError: true),
    );
  }
}

class const _RenotesList({
  required final Account account,
  required final String noteId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final renotes = ref.watch(renotesNotifierProvider(account, noteId));

    return Column(
      children: [
        if (renotes.value?.items case final notes? when notes.isNotEmpty)
          ListView.separated(
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) => UserPreview(
              account: account,
              user: notes[index].user,
              onTap: () =>
                  context.push('/$account/users/${notes[index].userId}'),
              onLongPress: () => showUserSheet(
                context: context,
                account: account,
                userId: notes[index].userId,
              ),
            ),
            separatorBuilder: (context, index) => const Divider(height: 0.0),
            itemCount: notes.length,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
          ),
        PaginationBottomWidget(
          paginationState: renotes,
          noItemsLabel: t.misskey.noUsers,
          loadMore: () => ref
              .read(renotesNotifierProvider(account, noteId).notifier)
              .loadMore(skipError: true),
        ),
      ],
    );
  }
}

class const _ReactionsList({
  required final Account account,
  required final String noteId,
  required final double horizontalPadding,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedReaction = useState<String?>(null);
    final note = ref.watch(noteNotifierProvider(account, noteId));
    final i = ref.watch(iNotifierProvider(account)).value;
    final (hideReactionUsers, hideReactionCountSetting) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (settings.hideReactionUsers, settings.hideReactionCount),
      ),
    );
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );
    final style = DefaultTextStyle.of(context).style;

    if (note == null || note.reactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final isMyNote =
        note.userId == i?.id ||
        (i == null &&
            note.user.username == account.username &&
            note.user.host == null);
    final hideReactionCount = switch (hideReactionCountSetting) {
      HideReactionCount.none => false,
      HideReactionCount.self => isMyNote,
      HideReactionCount.others => !isMyNote,
      HideReactionCount.all => true,
    };
    final reactions = note.reactions.entries
        .sortedBy<num>((entry) => -entry.value)
        .toList();
    final emojis = {...note.emojis, ...note.reactionEmojis};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: style.lineHeight * 2.2,
          child: ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) {
              final entry = reactions[index];
              final reaction = entry.key;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2.0),
                child: ElevatedButton(
                  onPressed: hideReactionUsers
                      ? () {}
                      : () => selectedReaction.value = reaction,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4.0,
                      horizontal: 6.0,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      side: reaction == selectedReaction.value
                          ? BorderSide(color: colors.accent)
                          : BorderSide.none,
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                    backgroundColor: colors.buttonBg,
                    elevation: 0.0,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmojiWidget(
                        style: style,
                        account: account,
                        emoji: reaction,
                        emojis: emojis,
                      ),
                      if (!hideReactionCount) ...[
                        const SizedBox(width: 4.0),
                        Text('${entry.value}'),
                      ],
                    ],
                  ),
                ),
              );
            },
            separatorBuilder: (context, index) => const SizedBox(width: 8.0),
            itemCount: reactions.length,
          ),
        ),
        if (!hideReactionUsers)
          if (selectedReaction.value case final reaction?)
            _ReactionUsersList(
              account: account,
              noteId: noteId,
              reaction: reaction,
            ),
      ],
    );
  }
}

class const _ReactionUsersList({
  required final Account account,
  required final String noteId,
  required final String reaction,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactions = ref.watch(
      reactionsNotifierProvider(account, noteId, reaction),
    );

    return Column(
      children: [
        if (reactions.value?.items case final items? when items.isNotEmpty)
          ListView.separated(
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) => UserPreview(
              account: account,
              user: items[index].user,
              onTap: () =>
                  context.push('/$account/users/${items[index].user.id}'),
              onLongPress: () => showUserSheet(
                context: context,
                account: account,
                userId: items[index].user.id,
              ),
            ),
            separatorBuilder: (context, index) => const Divider(height: 0.0),
            itemCount: items.length,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
          ),
        PaginationBottomWidget(
          paginationState: reactions,
          noItemsLabel: t.misskey.noUsers,
          loadMore: () => ref
              .read(
                reactionsNotifierProvider(account, noteId, reaction).notifier,
              )
              .loadMore(skipError: true),
        ),
      ],
    );
  }
}

class const _QuotesList({
  required final Account account,
  required final String noteId,
  required final bool showSubNoteFooter,
  required final double verticalPadding,
  required final double horizontalPadding,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotes = ref.watch(noteQuotesNotifierProvider(account, noteId));

    return Column(
      children: [
        if (quotes.value?.items case final notes? when notes.isNotEmpty)
          ListView.separated(
            padding: EdgeInsets.zero,
            itemBuilder: (context, index) => ChannelColorBarBox(
              note: notes[index],
              barBottomPadding: showSubNoteFooter
                  ? index == notes.length - 1
                        ? min(verticalPadding, 8.0)
                        : 8.0
                  : 0.0,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: horizontalPadding - 4.0,
                ),
                child: NoteSubWidget(
                  account: account,
                  noteId: notes[index].id,
                  barBottomPadding:
                      showSubNoteFooter && index == notes.length - 1
                      ? min(verticalPadding, 8.0)
                      : null,
                ),
              ),
            ),
            separatorBuilder: (context, index) => const Divider(height: 0.0),
            itemCount: notes.length,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
          ),
        PaginationBottomWidget(
          paginationState: quotes,
          noItemsLabel: t.misskey.noNotes,
          loadMore: () => ref
              .read(noteQuotesNotifierProvider(account, noteId).notifier)
              .loadMore(skipError: true),
        ),
      ],
    );
  }
}
