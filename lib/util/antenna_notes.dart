import 'package:misskey_dart/misskey_dart.dart';

bool isRemovedFromAntenna(Note note, Set<String> removedNoteIds) {
  return removedNoteIds.contains(note.id) ||
      (note.renoteId != null && removedNoteIds.contains(note.renoteId)) ||
      (note.renote?.id != null && removedNoteIds.contains(note.renote!.id));
}
