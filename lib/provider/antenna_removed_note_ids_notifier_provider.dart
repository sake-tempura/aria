import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/account.dart';

part 'antenna_removed_note_ids_notifier_provider.g.dart';

@riverpod
class AntennaRemovedNoteIdsNotifier extends _$AntennaRemovedNoteIdsNotifier {
  @override
  Set<String> build(Account account, String antennaId) {
    return {};
  }

  void add(String noteId) {
    if (!state.contains(noteId)) {
      state = {...state, noteId};
    }
  }
}
