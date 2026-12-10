import 'dart:math';

import 'package:collection/collection.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/account.dart';
import '../model/streaming/note_update_event.dart';
import '../util/append_content_warning.dart';
import '../util/reaction.dart';
import '../util/role_permissions.dart';
import 'api/i_notifier_provider.dart';
import 'api/misskey_provider.dart';
import 'note_is_deleted_notifier_provider.dart';
import 'note_notifier_provider.dart';

part 'notes_notifier_provider.g.dart';

@Riverpod(keepAlive: true)
class ReactionPendingNotifier extends _$ReactionPendingNotifier {
  @override
  bool build(Account account, String noteId, String reaction) => false;

  void setPending(bool pending) {
    if (state == pending) return;
    state = pending;
  }
}

@Riverpod(keepAlive: true)
class NotesNotifier extends _$NotesNotifier {
  @override
  void build(Account account) {}

  Misskey get _misskey => ref.read(misskeyProvider(account));

  void add(Note note, {bool detail = true}) {
    if (note.renote case final renote?) {
      add(renote);
    } else if (note.renoteId case final renoteId? when detail) {
      if (ref.read(noteNotifierProvider(account, renoteId)) == null) {
        remove(renoteId);
      }
    }
    if (note.reply case final reply?) {
      add(reply, detail: false);
    } else if (note.replyId case final replyId? when detail) {
      if (ref.read(noteNotifierProvider(account, replyId)) == null) {
        remove(replyId);
      }
    }
    final cachedNote = ref.read(noteNotifierProvider(account, note.id));
    ref
        .read(noteNotifierProvider(account, note.id).notifier)
        .updateNote(
          note.copyWith(
            cw: note.user.mandatoryCW != null
                ? appendContentWarning(note.cw, note.user.mandatoryCW)
                : note.cw,
            reactionCount:
                note.reactionCount ??
                note.reactions.values.fold<int>(
                  0,
                  (acc, reaction) => acc + reaction,
                ),
            renote:
                note.renote ??
                switch (note.renoteId) {
                  final renoteId? => ref.read(
                    noteNotifierProvider(account, renoteId),
                  ),
                  _ => null,
                },
            reply:
                note.reply ??
                switch (note.replyId) {
                  final replyId? => ref.read(
                    noteNotifierProvider(account, replyId),
                  ),
                  _ => null,
                },
            poll: detail ? note.poll : cachedNote?.poll,
            myReaction: detail ? note.myReaction : cachedNote?.myReaction,
          ),
        );
  }

  void addAll(Iterable<Note> notes) {
    for (final note in notes) {
      add(note);
    }
  }

  Future<Note> show(String noteId) async {
    final note = await _misskey.notes.show(NotesShowRequest(noteId: noteId));
    add(note);
    return note;
  }

  void remove(String noteId) {
    ref.invalidate(noteNotifierProvider(account, noteId));
    ref
        .read(noteIsDeletedNotifierProvider(account, noteId).notifier)
        .markAsDeleted();
  }

  Future<void> delete(String noteId) async {
    await _misskey.notes.delete(NotesDeleteRequest(noteId: noteId));
    remove(noteId);
  }

  void addReaction(String noteId, Reacted reacted) {
    final note = ref.read(noteNotifierProvider(account, noteId));
    if (note == null) {
      return;
    }
    // ignore: riverpod_lint/only_use_keep_alive_inside_keep_alive
    final i = ref.read(iNotifierProvider(account)).value;
    final isMyReaction = reacted.userId == i?.id;
    final currentMyReactions = noteMyReactions(note);
    if (isMyReaction &&
        currentMyReactions.any(
          (reaction) => isSameReactionForCompare(reaction, reacted.reaction),
        )) {
      return;
    }
    final reactions = Map.of(note.reactions);
    reactions[reacted.reaction] = (reactions[reacted.reaction] ?? 0) + 1;
    final emoji = reacted.emoji;
    final reactionEmojis = Map.of(note.reactionEmojis);
    if (emoji != null &&
        reacted.reaction.startsWith(':') &&
        !reacted.reaction.endsWith('@.:')) {
      reactionEmojis[emoji.name] = emoji.url;
    }
    ref
        .read(noteNotifierProvider(account, noteId).notifier)
        .updateNote(
          note.copyWith(
            reactionCount: (note.reactionCount ?? 0) + 1,
            reactions: reactions,
            reactionEmojis: reactionEmojis,
            myReaction: isMyReaction ? reacted.reaction : note.myReaction,
            myReactions: isMyReaction
                ? [...currentMyReactions, reacted.reaction]
                : note.myReactions,
          ),
        );
  }

  void removeReaction(String noteId, Unreacted unreacted) {
    final note = ref.read(noteNotifierProvider(account, noteId));
    if (note == null) {
      return;
    }
    // ignore: riverpod_lint/only_use_keep_alive_inside_keep_alive
    final i = ref.read(iNotifierProvider(account)).value;
    final isMyReaction = unreacted.userId == i?.id;
    final currentMyReactions = noteMyReactions(note);
    if (isMyReaction &&
        !currentMyReactions.any(
          (reaction) => isSameReactionForCompare(reaction, unreacted.reaction),
        )) {
      return;
    }
    final remainingMyReactions = isMyReaction
        ? currentMyReactions
              .where(
                (reaction) =>
                    !isSameReactionForCompare(reaction, unreacted.reaction),
              )
              .toList()
        : currentMyReactions;
    final reactions = Map<String, int>.of(note.reactions);
    final reactionKey = findReactionKey(
      reactions,
      unreacted.reaction,
      localHost: account.host,
    );
    if (reactionKey == null && !isMyReaction) {
      return;
    }
    if (reactionKey != null) {
      final reactionCount = reactions[reactionKey] ?? 0;
      if (reactionCount <= 1) {
        reactions.remove(reactionKey);
      } else {
        reactions[reactionKey] = reactionCount - 1;
      }
    }
    ref
        .read(noteNotifierProvider(account, noteId).notifier)
        .updateNote(
          note.copyWith(
            reactionCount: max(
              0,
              (note.reactionCount ?? 0) - (reactionKey == null ? 0 : 1),
            ),
            reactions: reactions,
            myReaction: isMyReaction
                ? remainingMyReactions.lastOrNull
                : note.myReaction,
            myReactions: isMyReaction
                ? remainingMyReactions.isEmpty
                      ? null
                      : remainingMyReactions
                : note.myReactions,
          ),
        );
  }

  void addVote(String noteId, PollVoted pollVoted) {
    final note = ref.read(noteNotifierProvider(account, noteId));
    if (note == null) {
      return;
    }
    final poll = note.poll;
    if (poll == null) return;
    // ignore: riverpod_lint/only_use_keep_alive_inside_keep_alive
    final i = ref.read(iNotifierProvider(account)).value;
    final isMyVote = pollVoted.userId == i?.id;
    if (isMyVote && poll.choices[pollVoted.choice].isVoted) {
      return;
    }
    final choices = poll.choices.toList();
    choices[pollVoted.choice] = choices[pollVoted.choice].copyWith(
      votes: choices[pollVoted.choice].votes + 1,
      isVoted: isMyVote,
    );
    ref
        .read(noteNotifierProvider(account, noteId).notifier)
        .updateNote(note.copyWith(poll: poll.copyWith(choices: choices)));
  }

  void updateNote(String noteId, Updated updated) {
    if (updated.note case final note?) {
      add(note);
    } else {
      final note = ref.read(noteNotifierProvider(account, noteId));
      if (note == null) return;
      add(
        note.copyWith(
          text: updated.text,
          cw: updated.cw,
          updatedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> react(String noteId, String reaction) async {
    final emoji = canonicalizeCustomEmojiReaction(
      reaction,
      localHost: account.host,
    );
    final pendingNotifier = ref.read(
      reactionPendingNotifierProvider(account, noteId, emoji).notifier,
    );
    pendingNotifier.setPending(true);
    var addedOptimistically = false;
    final cachedNote = ref.read(noteNotifierProvider(account, noteId));
    if (cachedNote != null) {
      final myReactions = noteMyReactions(cachedNote);
      if (!myReactions.any((item) => isSameReactionForCompare(item, emoji))) {
        add(
          cachedNote.copyWith(
            reactionCount: (cachedNote.reactionCount ?? 0) + 1,
            reactions: {
              ...cachedNote.reactions,
              emoji: (cachedNote.reactions[emoji] ?? 0) + 1,
            },
            myReaction: emoji,
            myReactions: [...myReactions, emoji],
          ),
        );
        addedOptimistically = true;
      }
    }
    try {
      try {
        await _misskey.notes.reactions.create(
          NotesReactionsCreateRequest(noteId: noteId, reaction: reaction),
        );
      } catch (_) {
        if (addedOptimistically) {
          _rollbackOptimisticReaction(noteId, emoji);
        }
        rethrow;
      }
      final note = await _misskey.notes.show(NotesShowRequest(noteId: noteId));
      if (note.myReaction == null && note.myReactions == null) {
        final currentNote = ref.read(noteNotifierProvider(account, noteId));
        final myReactions = currentNote == null
            ? [emoji]
            : noteMyReactions(currentNote);
        final mergedMyReactions =
            myReactions.any((item) => isSameReactionForCompare(item, emoji))
            ? myReactions
            : [...myReactions, emoji];
        add(
          note.copyWith(
            myReaction: mergedMyReactions.lastOrNull,
            myReactions: mergedMyReactions,
          ),
        );
      } else {
        add(note);
      }
    } finally {
      pendingNotifier.setPending(false);
    }
  }

  void _rollbackOptimisticReaction(String noteId, String emoji) {
    final currentNote = ref.read(noteNotifierProvider(account, noteId));
    if (currentNote == null) return;
    final currentMyReactions = noteMyReactions(currentNote);
    if (!currentMyReactions.any(
      (reaction) => isSameReactionForCompare(reaction, emoji),
    )) {
      return;
    }
    final reactions = Map.of(currentNote.reactions);
    final reactionKey =
        findReactionKey(reactions, emoji, localHost: account.host) ?? emoji;
    final count = reactions[reactionKey] ?? 0;
    if (count <= 1) {
      reactions.remove(reactionKey);
    } else {
      reactions[reactionKey] = count - 1;
    }
    final remainingMyReactions = currentMyReactions.toList();
    final index = remainingMyReactions.lastIndexWhere(
      (reaction) => isSameReactionForCompare(reaction, emoji),
    );
    if (index >= 0) {
      remainingMyReactions.removeAt(index);
    }
    add(
      currentNote.copyWith(
        reactionCount: max(0, (currentNote.reactionCount ?? 0) - 1),
        reactions: reactions,
        myReaction: remainingMyReactions.lastOrNull,
        myReactions: remainingMyReactions.isEmpty ? null : remainingMyReactions,
      ),
    );
  }

  Future<void> unreact(String noteId, {String? reaction}) async {
    await _misskey.notes.reactions.delete(
      NotesReactionsDeleteRequest(noteId: noteId, reaction: reaction),
    );
    final cachedNote = ref.read(noteNotifierProvider(account, noteId));
    if (cachedNote != null) {
      final currentReactions = [
        ...?cachedNote.myReactions,
        if (cachedNote.myReactions == null && cachedNote.myReaction != null)
          cachedNote.myReaction!,
      ];
      final deletedReactions = reaction != null
          ? currentReactions
                .where((item) => isSameReactionForCompare(item, reaction))
                .toList()
          : currentReactions;
      final remainingReactions = reaction != null
          ? currentReactions
                .where((item) => !isSameReactionForCompare(item, reaction))
                .toList()
          : <String>[];
      final reactions = Map.of(cachedNote.reactions);
      var reactionCount = cachedNote.reactionCount ?? 0;
      for (final deletedReaction in deletedReactions) {
        final reactionKey = reaction == null
            ? deletedReaction
            : findReactionKey(reactions, reaction, localHost: account.host) ??
                  deletedReaction;
        final count = reactions[reactionKey] ?? 0;
        if (count <= 1) {
          reactions.remove(reactionKey);
        } else {
          reactions[reactionKey] = count - 1;
        }
        reactionCount = max(0, reactionCount - 1);
      }
      add(
        cachedNote.copyWith(
          reactionCount: reactionCount,
          reactions: reactions,
          myReaction: remainingReactions.lastOrNull,
          myReactions: remainingReactions.isEmpty ? null : remainingReactions,
        ),
      );
    }
    final note = await _misskey.notes.show(NotesShowRequest(noteId: noteId));
    add(note);
  }

  Future<void> changeReaction(String noteId, String reaction) async {
    await _misskey.notes.reactions.delete(
      NotesReactionsDeleteRequest(noteId: noteId),
    );
    await react(noteId, reaction);
  }

  Future<void> vote(String noteId, int choice) async {
    await _misskey.notes.polls.vote(
      NotesPollsVoteRequest(noteId: noteId, choice: choice),
    );
    final note = await _misskey.notes.show(NotesShowRequest(noteId: noteId));
    if (note.poll case NotePoll(:final choices)) {
      if (!choices[choice].isVoted) {
        add(
          note.copyWith(
            poll: note.poll?.copyWith(
              choices: [
                ...choices.sublist(0, choice),
                choices[choice].copyWith(
                  votes: choices[choice].votes + 1,
                  isVoted: true,
                ),
                ...choices.sublist(choice + 1),
              ],
            ),
          ),
        );
      }
    } else {
      add(note);
    }
  }
}
