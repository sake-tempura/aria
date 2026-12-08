import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../user_relations_revision_provider.dart';
import 'endpoints_notifier_provider.dart';
import 'misskey_provider.dart';

part 'reaction_visibility_provider.g.dart';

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
    if (!endpoints.contains('notes/custom-timeline')) return true;

    final reactions = await ref
        .watch(misskeyProvider(account))
        .notes
        .reactions
        .reactions(
          NotesReactionsRequest(noteId: noteId, type: emoji, limit: 1),
        );
    return reactions.isNotEmpty;
  } catch (_) {
    return true;
  }
}
