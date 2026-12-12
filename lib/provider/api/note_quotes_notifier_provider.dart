import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import '../notes_notifier_provider.dart';
import 'misskey_provider.dart';

part 'note_quotes_notifier_provider.g.dart';

@riverpod
class NoteQuotesNotifier extends _$NoteQuotesNotifier {
  @override
  Stream<PaginationState<Note>> build(Account account, String noteId) async* {
    _untilId = null;
    final notes = await _fetchQuotes();
    yield PaginationState(items: notes.toList(), isLastLoaded: notes.isEmpty);
  }

  String? _untilId;

  Future<Iterable<Note>> _fetchQuotes() async {
    final untilId = _untilId;
    final notes = await ref
        .read(misskeyProvider(account))
        .notes
        .quotes(
          NotesQuotesRequest(noteId: noteId, untilId: untilId, limit: 30),
        );
    ref.read(notesNotifierProvider(account).notifier).addAll(notes);
    _untilId = notes.lastOrNull?.id;
    if (untilId != null) {
      return notes.where((note) => note.id.compareTo(untilId) < 0);
    }
    return notes;
  }

  Future<void> loadMore({bool skipError = false}) async {
    if (!ref.mounted || state.isLoading || (state.hasError && !skipError)) {
      return;
    }
    final value = skipError ? state.value : await future;
    if (!ref.mounted) {
      return;
    }
    if (value?.isLastLoaded ?? false) {
      return;
    }
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(() async {
      final notes = await _fetchQuotes();
      return PaginationState(
        items: [...?value?.items, ...notes],
        isLastLoaded: notes.isEmpty,
      );
    });
    if (!ref.mounted) {
      return;
    }
    state = next;
  }
}
