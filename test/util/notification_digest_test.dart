import 'package:aria/util/notification_digest.dart';
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_note.dart';
import '../test_util/dummy_user_lite.dart';

INotificationsResponse notification(Note? note) {
  return INotificationsResponse(
    id: 'notification',
    createdAt: DateTime.utc(2024, 1, 2, 3, 4),
    type: NotificationType.mention,
    user: dummyUserLite,
    note: note,
  );
}

void main() {
  test('notification digest excludes direct and local-only notes entirely', () {
    final prepared = prepareNotificationsForDigest([
      notification(
        dummyNote.copyWith(
          text: 'direct secret',
          visibility: NoteVisibility.specified,
        ),
      ),
      notification(dummyNote.copyWith(text: 'local secret', localOnly: true)),
      notification(dummyNote.copyWith(text: 'public text')),
    ]);

    expect(prepared.count, 1);
    expect(prepared.promptInput, contains('public text'));
    expect(prepared.promptInput, isNot(contains('direct secret')));
    expect(prepared.promptInput, isNot(contains('local secret')));
    expect(prepared.promptInput, isNot(contains('n2')));
    expect(prepared.includesFollowersOnlyContent, isFalse);
  });

  test('notification digest omits followers-only bodies', () {
    final prepared = prepareNotificationsForDigest([
      notification(
        dummyNote.copyWith(
          text: 'followers secret',
          visibility: NoteVisibility.followers,
        ),
      ),
    ]);

    expect(prepared.count, 1);
    expect(prepared.promptInput, contains('followers-only content omitted'));
    expect(prepared.promptInput, isNot(contains('followers secret')));
    expect(prepared.includesHomeContent, isFalse);
    expect(prepared.includesFollowersOnlyContent, isTrue);
  });

  test(
    'notification digest includes home bodies and reports confirmation need',
    () {
      final prepared = prepareNotificationsForDigest([
        notification(
          dummyNote.copyWith(
            cw: 'cw text',
            text: 'home text',
            visibility: NoteVisibility.home,
          ),
        ),
      ]);

      expect(prepared.promptInput, contains('[CW: cw text] home text'));
      expect(prepared.includesHomeContent, isTrue);
      expect(prepared.includesFollowersOnlyContent, isFalse);
    },
  );

  test('notification digest normalizes and truncates note text', () {
    final prepared = prepareNotificationsForDigest([
      notification(
        dummyNote.copyWith(
          text: '  first\n\nsecond  ${'x' * notificationDigestMaxTextChars}  ',
        ),
      ),
    ]);

    expect(prepared.promptInput, contains('first second'));
    expect(
      prepared.promptInput.characters.length,
      lessThan(notificationDigestMaxTextChars + 100),
    );
    expect(prepared.promptInput, contains('…'));
  });
}
