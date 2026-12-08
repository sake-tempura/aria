import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/reaction_visibility_provider.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../provider/note_notifier_provider.dart';
import '../../util/decode_custom_emoji.dart';
import 'reaction_button.dart';

class const ReactionsViewer({
  super.key,
  required final Account account,
  required final String noteId,
  final bool showAllReactions = false,
  final Note? note,
}) extends HookConsumerWidget {
  Map<String, int> _mergeReactions(Map<String, int> reactions) {
    final groups = reactions.entries.groupListsBy(
      (reaction) => reaction.key.startsWith(':'),
    );
    final customEmojiReactions = groups[true]
        ?.map((reaction) {
          final (name, host) = decodeCustomEmoji(reaction.key);
          return (
            emoji: reaction.key,
            name: name,
            host: host,
            count: reaction.value,
          );
        })
        .groupFoldBy<
          String?,
          ({String emoji, String? host, int count, int totalCount})
        >(
          (reaction) => reaction.name,
          (acc, reaction) =>
              (acc == null ||
                  reaction.host == null ||
                  (acc.host != null && acc.count < reaction.count))
              ? (
                  emoji: reaction.emoji,
                  host: reaction.host,
                  count: reaction.count,
                  totalCount: (acc?.totalCount ?? 0) + reaction.count,
                )
              : (
                  emoji: acc.emoji,
                  host: acc.host,
                  count: acc.count,
                  totalCount: acc.totalCount + reaction.count,
                ),
        )
        .map((key, value) => MapEntry(value.emoji, value.totalCount));
    return Map.fromEntries(
      [
        ...?groups[false],
        ...?customEmojiReactions?.entries,
      ].sortedBy<num>((e) => -e.value),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = this.note ?? ref.watch(noteNotifierProvider(account, noteId));
    if (note == null) {
      return const SizedBox.shrink();
    }
    final (scale, shouldMergeReactions, reactionChecksMuting) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (
          settings.reactionsDisplayScale,
          settings.mergeReactionsByName,
          settings.reactionChecksMuting,
        ),
      ),
    );
    final initialReactions = useMemoized(() {
      if (shouldMergeReactions) {
        return _mergeReactions(note.reactions);
      } else {
        return Map.fromEntries(
          note.reactions.entries.sortedBy<num>((e) => -e.value),
        );
      }
    }, [shouldMergeReactions]);
    final previousReactionEmojis = useRef<Iterable<String>?>(null);
    final reactions = useState(initialReactions);
    useEffect(() {
      if (previousReactionEmojis.value == null) {
        previousReactionEmojis.value = initialReactions.keys;
        return;
      }
      final newSource = shouldMergeReactions
          ? _mergeReactions(note.reactions)
          : Map.of(note.reactions);
      final newReactions = <String, int>{};
      for (final emoji in reactions.value.keys) {
        if (newSource.remove(emoji) case final count? when count > 0) {
          newReactions[emoji] = count;
        }
      }
      newReactions.addAll(newSource);
      previousReactionEmojis.value = reactions.value.keys;
      reactions.value = newReactions;
      return;
    }, [note.reactions]);
    const maxReactions = 20;
    final showAllReactions = useState(this.showAllReactions);
    bool checkVisibility(String emoji, int count) {
      return ref
              .watch(reactionVisibilityProvider(account, note.id, emoji, count))
              .value ??
          true;
    }

    final visibleReactions = <MapEntry<String, int>>[];
    for (final reaction in reactions.value.entries) {
      var isVisible =
          !reactionChecksMuting ||
          note.id.isEmpty ||
          checkVisibility(
            reaction.key,
            note.reactions[reaction.key] ?? reaction.value,
          );
      if (!isVisible && shouldMergeReactions) {
        final (name, _) = decodeCustomEmoji(reaction.key);
        if (name != null) {
          for (final source in note.reactions.entries) {
            if (source.key == reaction.key || source.value <= 0) continue;
            final (sourceName, _) = decodeCustomEmoji(source.key);
            if (sourceName == name &&
                checkVisibility(source.key, source.value)) {
              isVisible = true;
              break;
            }
          }
        }
      }
      if (isVisible) {
        visibleReactions.add(reaction);
      }
    }

    return Wrap(
      spacing: 4.0,
      runSpacing: 4.0,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ...visibleReactions
            .take(
              showAllReactions.value ? visibleReactions.length : maxReactions,
            )
            .map(
              (reaction) => ReactionButton(
                account: account,
                note: note,
                emoji: reaction.key,
                count: reaction.value,
                isNewReaction: switch (previousReactionEmojis.value) {
                  final emojis? => !emojis.contains(reaction.key),
                  _ => false,
                },
              ),
            ),
        if (!showAllReactions.value && visibleReactions.length > maxReactions)
          TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.all(2.0 * scale),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => showAllReactions.value = true,
            child: Padding(
              padding: EdgeInsets.all(4.0 * scale),
              child: Text(
                t.misskey.more,
                style: TextStyle(
                  fontSize:
                      DefaultTextStyle.of(context).style.fontSize! * scale,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
