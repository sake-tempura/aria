import 'package:misskey_dart/misskey_dart.dart';

bool _canonicallyPublic(NoteVisibility visibility) {
  return visibility == NoteVisibility.public ||
      visibility == NoteVisibility.publicNonLtl;
}

bool isVisibilityPolicyTarget({
  required NoteVisibility visibility,
  required bool hasChannel,
}) {
  return !hasChannel &&
      (visibility == NoteVisibility.public ||
          visibility == NoteVisibility.publicNonLtl ||
          visibility == NoteVisibility.home);
}

/// Mirrors Tempura's `resolveNoteVisibilityForCreate` for values the client
/// can know before posting.
///
/// Pass the visibility after channel coercion: channel notes are `public`.
/// Server-only inputs such as sensitive words and silenced remote hosts default
/// to false because public meta does not expose them.
NoteVisibility resolveNoteVisibilityForCreate({
  required NoteVisibility visibility,
  UserPolicies? policies,
  bool hasChannel = false,
  bool containsSensitiveWords = false,
  bool isSilencedRemoteUser = false,
  NoteVisibility? replyVisibility,
  NoteVisibility? renoteVisibility,
}) {
  var resolved = visibility;
  final canPublicNote = policies?.canPublicNote ?? true;
  final canPublicNonLtlNote = policies?.canPublicNonLtlNote ?? true;
  final canHomeNote = policies?.canHomeNote ?? true;

  if (isVisibilityPolicyTarget(visibility: resolved, hasChannel: hasChannel)) {
    if (containsSensitiveWords) {
      resolved = canHomeNote ? NoteVisibility.home : NoteVisibility.followers;
    } else {
      if (resolved == NoteVisibility.public && !canPublicNote) {
        resolved = canHomeNote ? NoteVisibility.home : NoteVisibility.followers;
      }
      if (resolved == NoteVisibility.home && !canHomeNote) {
        resolved = NoteVisibility.followers;
      }
    }
  }

  if (resolved == NoteVisibility.publicNonLtl &&
      !hasChannel &&
      !canPublicNonLtlNote) {
    resolved = canHomeNote ? NoteVisibility.home : NoteVisibility.followers;
  }

  if (resolved == NoteVisibility.public && isSilencedRemoteUser) {
    resolved = NoteVisibility.home;
  }

  switch (renoteVisibility) {
    case NoteVisibility.public || NoteVisibility.publicNonLtl || null:
      break;
    case NoteVisibility.home:
      if (_canonicallyPublic(resolved)) {
        resolved = NoteVisibility.home;
      }
    case NoteVisibility.followers:
      // Tempura intentionally does not downgrade public_non_ltl here.
      if (resolved == NoteVisibility.public ||
          resolved == NoteVisibility.home) {
        resolved = NoteVisibility.followers;
      }
    case NoteVisibility.specified:
      break;
  }

  switch (replyVisibility) {
    case NoteVisibility.public || NoteVisibility.publicNonLtl || null:
      break;
    case NoteVisibility.home:
      if (_canonicallyPublic(resolved)) {
        resolved = NoteVisibility.home;
      }
    case NoteVisibility.followers:
      if (_canonicallyPublic(resolved) || resolved == NoteVisibility.home) {
        resolved = NoteVisibility.followers;
      }
    case NoteVisibility.specified:
      if (resolved != NoteVisibility.specified) {
        resolved = NoteVisibility.specified;
      }
  }

  if (resolved == NoteVisibility.home && !hasChannel && !canHomeNote) {
    resolved = NoteVisibility.followers;
  }

  return resolved;
}

/// Whether selecting [visibility] in the composer preserves that exact
/// visibility after Tempura's create-time resolution for the visible reply or
/// renote target.
bool canSelectVisibilityForCreate({
  required NoteVisibility visibility,
  UserPolicies? policies,
  NoteVisibility? replyVisibility,
  NoteVisibility? renoteVisibility,
}) {
  return resolveNoteVisibilityForCreate(
        visibility: visibility,
        policies: policies,
        replyVisibility: replyVisibility,
        renoteVisibility: renoteVisibility,
      ) ==
      visibility;
}
