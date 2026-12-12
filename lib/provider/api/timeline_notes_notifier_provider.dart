import 'dart:async';

import 'package:collection/collection.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/id.dart';
import '../../model/pagination_state.dart';
import '../../model/tab_settings.dart';
import '../../model/tab_type.dart';
import '../../util/antenna_notes.dart';
import '../../util/custom_timeline_filter.dart';
import '../../util/provider_disposed.dart';
import '../antenna_removed_note_ids_notifier_provider.dart';
import '../notes_notifier_provider.dart';
import 'misskey_provider.dart';

part 'timeline_notes_notifier_provider.g.dart';

@riverpod
class TimelineNotesNotifier extends _$TimelineNotesNotifier {
  @override
  Stream<PaginationState<Note>> build(
    TabSettings tabSettings, {
    String? untilId,
  }) async* {
    if (!ref.mounted) {
      return;
    }
    if (tabSettings.tabType == TabType.antenna) {
      ref.listen(
        antennaRemovedNoteIdsNotifierProvider(
          tabSettings.account,
          tabSettings.antennaId!,
        ),
        (_, removedNoteIds) {
          if (!ref.mounted) return;
          final value = state.value;
          if (value == null) return;
          state = AsyncValue.data(
            value.copyWith(
              items: value.items
                  .where((note) => !isRemovedFromAntenna(note, removedNoteIds))
                  .toList(),
            ),
          );
        },
      );
    }
    _customTimelineCursor = null;
    _customTimelineExhausted = false;
    final response = tabSettings.tabType == TabType.user
        ? untilId != null
              ? switch (Id.tryParse(untilId)?.date) {
                  final untilDate? => await _fetchNotesEagerly(
                    untilDate: untilDate,
                    limit: 30,
                  ),
                  _ => await _fetchNotes(untilId: untilId),
                }
              : await _fetchNotesEagerly(untilDate: DateTime.now(), limit: 30)
        : await _fetchNotes(untilId: untilId, limit: 30);
    if (!ref.mounted) {
      return;
    }
    yield _paginationState(response);
    if (tabSettings.tabType != TabType.customTimeline &&
        response.isNotEmpty &&
        response.length < 10) {
      await loadMore();
    }
  }

  static const _customTimelineMaxPagesPerFetch = 5;

  String? _customTimelineCursor;
  bool _customTimelineExhausted = false;

  bool _isRemovedFromAntenna(Note note) {
    if (tabSettings.tabType != TabType.antenna) return false;
    final removedNoteIds = ref.read(
      antennaRemovedNoteIdsNotifierProvider(
        tabSettings.account,
        tabSettings.antennaId!,
      ),
    );
    return isRemovedFromAntenna(note, removedNoteIds);
  }

  NotesCustomTimelineRequest get _customTimelineRequest =>
      tabSettings.customTimeline ??
      const NotesCustomTimelineRequest(useHome: true);

  Future<Iterable<Note>> _fetchNotesFromCustomTimeline({
    String? untilId,
    DateTime? sinceDate,
    DateTime? untilDate,
    int? limit,
  }) async {
    if (!ref.mounted) {
      return const [];
    }
    final misskey = ref.read(misskeyProvider(tabSettings.account));
    final endpoint = tabSettings.endpoint;
    if (endpoint == null || endpoint.contains('//')) {
      return [];
    }
    final response = await misskey.apiService.post<List<dynamic>>(endpoint, {
      'untilId': ?untilId,
      'sinceDate': ?sinceDate?.millisecondsSinceEpoch,
      'untilDate': ?untilDate?.millisecondsSinceEpoch,
      'limit': ?limit,
      'withRenotes': tabSettings.withRenotes,
      'withReplies': tabSettings.withReplies,
      'withFiles': tabSettings.withFiles,
      ...?tabSettings.parameters,
    });
    return response.map((e) => Note.fromJson(e as Map<String, dynamic>));
  }

  Future<Iterable<Note>> _fetchTempuraCustomTimelineNotes({
    String? untilId,
    DateTime? sinceDate,
    DateTime? untilDate,
    int? limit,
  }) async {
    if (!ref.mounted) {
      return const [];
    }
    final misskey = ref.read(misskeyProvider(tabSettings.account));
    final matches = <Note>[];
    var cursor = _customTimelineCursor ?? untilId;
    for (var page = 0; page < _customTimelineMaxPagesPerFetch; page++) {
      if (!ref.mounted) {
        return const [];
      }
      final rawNotes = await misskey.notes.customTimeline(
        _customTimelineRequest.copyWith(
          sinceId: null,
          untilId: cursor,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          allowPartial: true,
        ),
      );
      if (rawNotes.isEmpty) {
        _customTimelineExhausted = true;
        break;
      }
      matches.addAll(
        rawNotes.where(
          (note) => matchesCustomTimelineRequest(note, _customTimelineRequest),
        ),
      );
      final oldest = rawNotes.last;
      if (oldest.id == cursor) {
        _customTimelineExhausted = true;
        break;
      }
      cursor = oldest.id;
      _customTimelineCursor = cursor;
      if (matches.isNotEmpty) break;
    }
    return matches;
  }

  PaginationState<Note> _paginationState(Iterable<Note> notes) {
    return PaginationState(
      items: notes.toList(),
      isLastLoaded:
          notes.isEmpty &&
          (tabSettings.tabType != TabType.customTimeline ||
              _customTimelineExhausted),
    );
  }

  Future<Iterable<Note>> _fetchNotes({
    String? untilId,
    DateTime? sinceDate,
    DateTime? untilDate,
    int? limit,
  }) async {
    if (!ref.mounted) {
      return const [];
    }
    final misskey = ref.read(misskeyProvider(tabSettings.account));
    final notes = await switch (tabSettings.tabType) {
      TabType.homeTimeline => misskey.notes.homeTimeline(
        NotesTimelineRequest(
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          withRenotes: tabSettings.withRenotes,
          withFiles: tabSettings.withFiles,
          allowPartial: true,
        ),
      ),
      TabType.localTimeline => misskey.notes.localTimeline(
        NotesLocalTimelineRequest(
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          withRenotes: tabSettings.withRenotes,
          withReplies: tabSettings.withReplies,
          withFiles: tabSettings.withFiles,
          allowPartial: true,
        ),
      ),
      TabType.hybridTimeline => misskey.notes.hybridTimeline(
        NotesHybridTimelineRequest(
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          withRenotes: tabSettings.withRenotes,
          withReplies: tabSettings.withReplies,
          withFiles: tabSettings.withFiles,
          allowPartial: true,
        ),
      ),
      TabType.globalTimeline => misskey.notes.globalTimeline(
        NotesGlobalTimelineRequest(
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          withRenotes: tabSettings.withRenotes,
          withFiles: tabSettings.withFiles,
        ),
      ),
      TabType.roleTimeline => misskey.roles.notes(
        RolesNotesRequest(
          roleId: tabSettings.roleId!,
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
        ),
      ),
      TabType.userList => misskey.notes.userListTimeline(
        UserListTimelineRequest(
          listId: tabSettings.listId!,
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          withRenotes: tabSettings.withRenotes,
          withFiles: tabSettings.withFiles,
          allowPartial: true,
        ),
      ),
      TabType.antenna => misskey.antennas.notes(
        AntennasNotesRequest(
          antennaId: tabSettings.antennaId!,
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          pagination: untilId != null
              ? Id.tryParse(untilId)?.date.millisecondsSinceEpoch.toString()
              : null,
        ),
      ),
      TabType.channel => misskey.channels.timeline(
        ChannelsTimelineRequest(
          channelId: tabSettings.channelId!,
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          allowPartial: true,
        ),
      ),
      TabType.hashtag => misskey.notes.searchByTag(
        NotesSearchByTagRequest(
          tag: tabSettings.hashtag!,
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          reply: tabSettings.withReplies ? null : false,
          withFiles: tabSettings.withFiles,
        ),
      ),
      TabType.mention => misskey.notes.mentions(
        NotesMentionsRequest(
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
        ),
      ),
      TabType.direct => misskey.notes.mentions(
        NotesMentionsRequest(
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          visibility: NoteVisibility.specified,
        ),
      ),
      TabType.user => misskey.users.notes(
        UsersNotesRequest(
          userId: tabSettings.userId!,
          untilId: untilId,
          sinceDate: sinceDate,
          untilDate: untilDate,
          limit: limit,
          withRenotes: tabSettings.withRenotes,
          withReplies: tabSettings.withReplies,
          withFiles: tabSettings.withFiles,
          withChannelNotes: true,
          allowPartial: true,
        ),
      ),
      TabType.notifications => throw UnsupportedError(
        '_fetchNote() for TabType.notifications is not supported',
      ),
      TabType.customTimeline => _fetchTempuraCustomTimelineNotes(
        untilId: untilId,
        sinceDate: sinceDate,
        untilDate: untilDate,
        limit: limit,
      ),
      TabType.custom => _fetchNotesFromCustomTimeline(
        untilId: untilId,
        sinceDate: sinceDate,
        untilDate: untilDate,
        limit: limit,
      ),
    };
    if (!ref.mounted) {
      return const [];
    }
    ref.read(notesNotifierProvider(tabSettings.account).notifier).addAll(notes);
    if (untilId != null) {
      return notes.where((note) => note.id.compareTo(untilId) < 0);
    } else if (untilDate != null) {
      return notes.where((note) => note.createdAt.isBefore(untilDate));
    } else {
      return notes;
    }
  }

  Future<Iterable<Note>> _fetchNotesEagerly({
    required DateTime untilDate,
    int? limit,
  }) async {
    final sinceDate = untilDate.subtract(const Duration(days: 100));
    final response = await _fetchNotes(
      sinceDate: sinceDate,
      untilDate: untilDate,
      limit: limit,
    );
    if (!ref.mounted) {
      return const [];
    }
    if (response.isNotEmpty) {
      return response;
    }
    return await _fetchNotes(untilDate: sinceDate, limit: limit);
  }

  Future<void> loadMore({bool skipError = false}) async {
    if (!ref.mounted || state.isLoading || (state.hasError && !skipError)) {
      return;
    }
    final value = state.hasError
        ? state.value ?? const PaginationState()
        : await futureOrNullOnProviderDisposed(future);
    if (value == null || !ref.mounted) {
      return;
    }
    if (value.isLastLoaded) {
      return;
    }
    bool shouldLoadMore = false;
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(() async {
      final response = tabSettings.tabType == TabType.user
          ? await _fetchNotesEagerly(untilDate: value.items.last.createdAt)
          : await _fetchNotes(untilId: value.items.lastOrNull?.id);
      if (!ref.mounted) {
        return value;
      }
      shouldLoadMore = response.isNotEmpty && response.length < 5;
      return PaginationState(
        items: [
          ...value.items,
          ...response,
        ].where((note) => !_isRemovedFromAntenna(note)).toList(),
        isLastLoaded: _paginationState(response).isLastLoaded,
      );
    });
    if (!ref.mounted) {
      return;
    }
    state = next;
    if (shouldLoadMore && tabSettings.tabType != TabType.customTimeline) {
      await loadMore();
    }
  }
}
