import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import '../../util/antenna_notes.dart';
import '../antenna_removed_note_ids_notifier_provider.dart';
import '../notes_notifier_provider.dart';
import 'misskey_provider.dart';

part 'antenna_notes_search_notifier_provider.g.dart';

@riverpod
class AntennaNotesSearchNotifier extends _$AntennaNotesSearchNotifier {
  @override
  Stream<PaginationState<Note>> build(
    Account account,
    String antennaId,
    String query,
  ) async* {
    ref.listen(antennaRemovedNoteIdsNotifierProvider(account, antennaId), (
      _,
      removedNoteIds,
    ) {
      final value = state.value;
      if (value == null) return;
      state = AsyncValue.data(
        value.copyWith(
          items: value.items
              .where((note) => !isRemovedFromAntenna(note, removedNoteIds))
              .toList(),
        ),
      );
    });
    final response = await _fetchNotes();
    yield PaginationState.fromIterable(response);
    if (response.isNotEmpty && response.length < 10) {
      await loadMore();
    }
  }

  Future<Iterable<Note>> _fetchNotes({String? untilId}) async {
    final notes = await ref
        .read(misskeyProvider(account))
        .antennas
        .notes(
          AntennasNotesRequest(
            antennaId: antennaId,
            query: query,
            untilId: untilId,
            limit: 30,
          ),
        );
    ref.read(notesNotifierProvider(account).notifier).addAll(notes);
    if (untilId != null) {
      return notes.where((note) => note.id.compareTo(untilId) < 0);
    } else {
      return notes;
    }
  }

  Future<void> loadMore({bool skipError = false}) async {
    if (!ref.mounted || state.isLoading || (state.hasError && !skipError)) {
      return;
    }
    final value = skipError ? state.value : await future;
    if (!ref.mounted || (value?.isLastLoaded ?? false)) {
      return;
    }
    bool shouldLoadMore = false;
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(() async {
      final response = await _fetchNotes(untilId: value?.items.lastOrNull?.id);
      if (!ref.mounted) {
        return value ?? const PaginationState<Note>();
      }
      shouldLoadMore = response.isNotEmpty && response.length < 10;
      final removedNoteIds = ref.read(
        antennaRemovedNoteIdsNotifierProvider(account, antennaId),
      );
      return PaginationState(
        items: [
          ...?value?.items,
          ...response,
        ].where((note) => !isRemovedFromAntenna(note, removedNoteIds)).toList(),
        isLastLoaded: response.isEmpty,
      );
    });
    if (!ref.mounted) {
      return;
    }
    state = next;
    if (shouldLoadMore) {
      await loadMore();
    }
  }
}
