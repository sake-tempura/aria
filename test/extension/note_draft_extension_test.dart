import 'package:aria/extension/note_draft_extension.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_note_draft.dart';

void main() {
  test('draft schedule request preserves lifecycle fields', () {
    final draft = dummyNoteDraft.copyWith(
      scheduledAt: DateTime.utc(2026, 1, 2),
      isActuallyScheduled: true,
      scheduledDelete: NotesScheduledDelete(
        deleteAt: DateTime.utc(2026, 1, 3),
        isScheduledForPrivate: true,
      ),
      deliveryTargets: const NoteDeliveryTargets(
        mode: NoteDeliveryTargetMode.exclude,
        hosts: ['example.com'],
      ),
    );

    final request = draft.toNotesDraftsCreateRequest();
    expect(request.scheduledDelete, draft.scheduledDelete);
    expect(request.deliveryTargets, draft.deliveryTargets);
  });

  test('legacy schedule request converts lifecycle fields', () {
    final draft = dummyNoteDraft.copyWith(
      scheduledAt: DateTime.utc(2026, 1, 2),
      scheduledDelete: const NotesScheduledDelete(
        deleteAfter: 60000,
        isScheduledForPrivate: true,
      ),
      deliveryTargets: const NoteDeliveryTargets(
        mode: NoteDeliveryTargetMode.include,
        hosts: ['example.com'],
      ),
    );

    final request = draft.toNotesScheduleCreateRequest();
    expect(request.scheduledDelete?.deleteAfter, const Duration(minutes: 1));
    expect(request.deliveryTargets, draft.deliveryTargets);
  });
}
