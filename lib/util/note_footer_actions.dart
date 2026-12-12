import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../extension/note_visibility_extension.dart';
import '../i18n/strings.g.dart';
import '../model/general_settings.dart';

List<NoteFooterAction> normalizeNoteFooterActions(Iterable<String> actions) {
  final values = NoteFooterAction.values.asNameMap();
  final normalized = <NoteFooterAction>[];
  for (final action in actions) {
    final value = values[action];
    if (value != null && !normalized.contains(value)) {
      normalized.add(value);
    }
  }
  return normalized;
}

void _insertBefore(
  List<NoteFooterAction> actions,
  NoteFooterAction action,
  NoteFooterAction before,
) {
  if (actions.contains(action)) return;
  final index = actions.indexOf(before);
  if (index < 0) {
    actions.add(action);
  } else {
    actions.insert(index, action);
  }
}

void _insertQuoteAction(List<NoteFooterAction> actions) {
  if (actions.contains(NoteFooterAction.quote)) return;
  final renoteIndex = actions.indexOf(NoteFooterAction.renote);
  if (renoteIndex >= 0) {
    actions.insert(renoteIndex + 1, NoteFooterAction.quote);
  } else {
    _insertBefore(actions, NoteFooterAction.quote, NoteFooterAction.menu);
  }
}

List<NoteFooterAction> getConfigurableNoteFooterActionsFor({
  required List<String> noteFooterActions,
  required bool showQuoteButton,
  required bool showLikeButton,
  required bool showClipButton,
  required bool showTranslateButton,
}) {
  final actions = normalizeNoteFooterActions(noteFooterActions);

  if (showQuoteButton) {
    _insertQuoteAction(actions);
  }
  if (showClipButton) {
    _insertBefore(actions, NoteFooterAction.clip, NoteFooterAction.menu);
  }
  if (showTranslateButton) {
    _insertBefore(actions, NoteFooterAction.translate, NoteFooterAction.menu);
  }

  return actions;
}

List<NoteFooterAction> getConfigurableNoteFooterActions(
  GeneralSettings settings,
) {
  return getConfigurableNoteFooterActionsFor(
    noteFooterActions: settings.noteFooterActions,
    showQuoteButton: settings.showQuoteButtonInNoteFooter,
    showLikeButton: settings.showLikeButtonInNoteFooter,
    showClipButton: settings.showClipButtonInNoteFooter,
    showTranslateButton: settings.showTranslateButtonInNoteFooter,
  );
}

List<NoteFooterAction> getEffectiveNoteFooterActionsFor({
  required List<String> noteFooterActions,
  required bool showQuoteButton,
  required bool showLikeButton,
  required bool showClipButton,
  required bool showTranslateButton,
}) {
  final actions = normalizeNoteFooterActions(noteFooterActions);

  if (!showQuoteButton) {
    actions.remove(NoteFooterAction.quote);
  } else {
    _insertQuoteAction(actions);
  }

  if (!showLikeButton) {
    actions.remove(NoteFooterAction.like);
  }

  if (!showClipButton) {
    actions.remove(NoteFooterAction.clip);
  } else {
    _insertBefore(actions, NoteFooterAction.clip, NoteFooterAction.menu);
  }

  if (!showTranslateButton) {
    actions.remove(NoteFooterAction.translate);
  } else {
    _insertBefore(actions, NoteFooterAction.translate, NoteFooterAction.menu);
  }

  return actions;
}

List<NoteFooterAction> getEffectiveNoteFooterActions(GeneralSettings settings) {
  return getEffectiveNoteFooterActionsFor(
    noteFooterActions: settings.noteFooterActions,
    showQuoteButton: settings.showQuoteButtonInNoteFooter,
    showLikeButton: settings.showLikeButtonInNoteFooter,
    showClipButton: settings.showClipButtonInNoteFooter,
    showTranslateButton: settings.showTranslateButtonInNoteFooter,
  );
}

bool isNoteFooterMenuAction(NoteFooterAction action) {
  return switch (action) {
    NoteFooterAction.reply ||
    NoteFooterAction.renote ||
    NoteFooterAction.like ||
    NoteFooterAction.reaction ||
    NoteFooterAction.clip ||
    NoteFooterAction.menu ||
    NoteFooterAction.quote ||
    NoteFooterAction.translate => false,
    _ => true,
  };
}

bool noteFooterMenuActionNeedsOwnership(NoteFooterAction action) {
  return switch (action) {
    NoteFooterAction.pin ||
    NoteFooterAction.reportAbuse ||
    NoteFooterAction.deleteAndEdit ||
    NoteFooterAction.makePrivate ||
    NoteFooterAction.delete ||
    NoteFooterAction.deleteWithFiles => true,
    _ => false,
  };
}

bool isNoteFooterMenuActionAvailable({
  required NoteFooterAction action,
  required Note note,
  required bool signedIn,
  required bool isMyNote,
  required bool canUseLlm,
  required bool canUseMakePrivate,
  required Uri? remoteUrl,
}) {
  return switch (action) {
    NoteFooterAction.details ||
    NoteFooterAction.copyContent ||
    NoteFooterAction.copyLink ||
    NoteFooterAction.copyNoteId => true,
    NoteFooterAction.copyRemoteLink ||
    NoteFooterAction.showOnRemote => remoteUrl != null,
    NoteFooterAction.embed =>
      remoteUrl == null &&
          note.effectiveVisibility != NoteVisibility.followers &&
          note.effectiveVisibility != NoteVisibility.specified,
    NoteFooterAction.summarizeNote =>
      canUseLlm &&
          ((note.text?.isNotEmpty ?? false) ||
              note.cw != null ||
              note.files.isNotEmpty),
    NoteFooterAction.llmTranslateNote =>
      canUseLlm && ((note.text?.isNotEmpty ?? false) || note.cw != null),
    NoteFooterAction.favorite || NoteFooterAction.muteThread => signedIn,
    NoteFooterAction.pin => signedIn && isMyNote,
    NoteFooterAction.reportAbuse => signedIn && !isMyNote,
    NoteFooterAction.deleteAndEdit ||
    NoteFooterAction.delete => signedIn && isMyNote,
    NoteFooterAction.makePrivate => signedIn && isMyNote && canUseMakePrivate,
    NoteFooterAction.deleteWithFiles =>
      signedIn && isMyNote && note.files.isNotEmpty,
    _ => false,
  };
}

String noteFooterActionLabel(NoteFooterAction action) {
  return switch (action) {
    NoteFooterAction.reply => t.misskey.reply,
    NoteFooterAction.renote => t.misskey.renote,
    NoteFooterAction.like => t.misskey.like,
    NoteFooterAction.reaction => t.misskey.reaction,
    NoteFooterAction.clip => t.misskey.clip,
    NoteFooterAction.menu => t.misskey.menu,
    NoteFooterAction.details => t.misskey.details,
    NoteFooterAction.quote => t.misskey.quote,
    NoteFooterAction.copyContent => t.misskey.copyContent,
    NoteFooterAction.copyLink => t.misskey.copyLink,
    NoteFooterAction.copyRemoteLink => t.misskey.copyRemoteLink,
    NoteFooterAction.showOnRemote => t.misskey.showOnRemote,
    NoteFooterAction.embed => t.misskey.embed,
    NoteFooterAction.translate => t.misskey.translate,
    NoteFooterAction.summarizeNote => t.aria.llmSummarize,
    NoteFooterAction.llmTranslateNote => t.aria.llmTranslateNote,
    NoteFooterAction.favorite => t.misskey.favorite,
    NoteFooterAction.muteThread => t.misskey.muteThread,
    NoteFooterAction.pin => t.misskey.pin,
    NoteFooterAction.reportAbuse => t.misskey.reportAbuse,
    NoteFooterAction.deleteAndEdit => t.misskey.deleteAndEdit,
    NoteFooterAction.makePrivate => t.aria.makePrivate,
    NoteFooterAction.delete => t.misskey.delete,
    NoteFooterAction.deleteWithFiles => t.aria.deleteWithFiles,
    NoteFooterAction.copyNoteId => t.misskey.copyNoteId,
  };
}

IconData noteFooterActionIcon(NoteFooterAction action) {
  return switch (action) {
    NoteFooterAction.reply => Icons.reply,
    NoteFooterAction.renote => Icons.repeat_rounded,
    NoteFooterAction.like => Icons.favorite_border,
    NoteFooterAction.reaction => Icons.add,
    NoteFooterAction.clip => Icons.attach_file,
    NoteFooterAction.menu => Icons.more_horiz,
    NoteFooterAction.details => Icons.info_outline,
    NoteFooterAction.quote => Icons.format_quote_outlined,
    NoteFooterAction.copyContent => Icons.copy,
    NoteFooterAction.copyLink => Icons.link,
    NoteFooterAction.copyRemoteLink => Icons.public,
    NoteFooterAction.showOnRemote => Icons.rocket_launch,
    NoteFooterAction.embed => Icons.code,
    NoteFooterAction.translate => Icons.translate,
    NoteFooterAction.summarizeNote => Icons.smart_toy,
    NoteFooterAction.llmTranslateNote => Icons.translate,
    NoteFooterAction.favorite => Icons.star_rounded,
    NoteFooterAction.muteThread => Icons.comments_disabled,
    NoteFooterAction.pin => Icons.push_pin,
    NoteFooterAction.reportAbuse => Icons.report,
    NoteFooterAction.deleteAndEdit => Icons.edit_outlined,
    NoteFooterAction.makePrivate => Icons.visibility_off,
    NoteFooterAction.delete => Icons.delete,
    NoteFooterAction.deleteWithFiles => Icons.delete_forever,
    NoteFooterAction.copyNoteId => Icons.tag,
  };
}
