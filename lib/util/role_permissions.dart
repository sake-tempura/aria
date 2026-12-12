import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../i18n/strings.g.dart';
import 'reaction.dart';

bool canCreateNoteWithPolicy(MeDetailed? i) {
  return (i?.isAdmin ?? false) || (i?.policies?.canCreateNote ?? true);
}

bool canFollowWithPolicy(MeDetailed? i) {
  return (i?.isAdmin ?? false) || (i?.policies?.canFollow ?? true);
}

bool canUseAdministratorBypassedRolePolicy(MeDetailed? i, bool? policy) {
  return (i?.isAdmin ?? false) || (policy ?? false);
}

bool canHomeNoteWithPolicy(MeDetailed? i) {
  return i?.policies?.canHomeNote ?? true;
}

bool canSearchUsersWithPolicy({MeDetailed? i, MetaResponse? meta}) {
  if (i == null) {
    return meta?.policies?.canSearchUsers ?? true;
  }
  return i.policies?.canSearchUsers ?? true;
}

int? reactionsPerNoteLimitWithPolicy(MeDetailed? i) {
  return i?.policies?.reactionsPerNoteLimit?.clamp(0, 20);
}

List<String> noteMyReactions(Note note) {
  return [
    ...?note.myReactions,
    if (note.myReactions == null && note.myReaction != null) note.myReaction!,
  ];
}

bool canAddReactionWithPolicy(MeDetailed? i, Note note) {
  final limit = reactionsPerNoteLimitWithPolicy(i);
  if (limit == null) return true;
  return noteMyReactions(note).map(normalizeReactionForCompare).toSet().length <
      limit;
}

void showReactionLimitMessage(BuildContext context, MeDetailed? i) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        t.aria.reactionLimitReached(
          limit: reactionsPerNoteLimitWithPolicy(i) ?? 0,
        ),
      ),
    ),
  );
}
