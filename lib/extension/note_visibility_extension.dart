import 'package:misskey_dart/misskey_dart.dart';

extension NoteEffectiveVisibility on Note {
  /// Tempura packs public_non_ltl as visibility=public + dontShowOnLtl=true.
  NoteVisibility get effectiveVisibility =>
      visibility == NoteVisibility.public && dontShowOnLtl
      ? NoteVisibility.publicNonLtl
      : visibility ?? NoteVisibility.public;
}

extension NoteDraftEffectiveVisibility on NoteDraft {
  NoteVisibility get effectiveVisibility => visibility ?? NoteVisibility.public;
}
