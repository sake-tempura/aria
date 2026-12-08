import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../user_relations_revision_provider.dart';
import 'endpoints_notifier_provider.dart';
import 'misskey_provider.dart';

part 'reaction_visibility_provider.g.dart';

const _legacyReactionTypes = {
  '👍': 'like',
  '❤': 'love',
  '😆': 'laugh',
  '🤔': 'hmm',
  '😮': 'surprise',
  '🎉': 'congrats',
  '💢': 'angry',
  '😥': 'confused',
  '😇': 'rip',
  '🍮': 'pudding',
  '⭐': 'star',
};

@riverpod
Future<bool> reactionVisibility(
  Ref ref,
  Account account,
  String noteId,
  String emoji,
  int count,
) async {
  if (account.isGuest) return true;
  ref.watch(userRelationsRevisionNotifierProvider(account));
  try {
    final endpoints = await ref.watch(
      endpointsNotifierProvider(account.host).future,
    );
    // notes/reactions filters muted/blocking users only on misskey-tempura.
    // There is no direct capability for it, so use representative Tempura endpoints.
    final isTempura = endpoints.any(
      (endpoint) => {
        'notes/custom-timeline',
        'notes/llm-gen',
        'notes/make-private',
        'quote-mute/create',
      }.contains(endpoint),
    );
    if (!isTempura) return true;

    final misskey = ref.watch(misskeyProvider(account));
    final types = [emoji, ?_legacyReactionTypes[emoji]];
    for (final type in types) {
      final reactions = await misskey.notes.reactions.reactions(
        NotesReactionsRequest(noteId: noteId, type: type, limit: 1),
      );
      if (reactions.isNotEmpty) return true;
    }
    return false;
  } catch (_) {
    return true;
  }
}
