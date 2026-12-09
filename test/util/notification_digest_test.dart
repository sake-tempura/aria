import 'package:aria/util/notification_digest.dart';
import 'package:characters/characters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_note.dart';
import '../test_util/dummy_user_lite.dart';

Map<String, NotificationDigestRef> digestRefs() {
  return {
    'n1': const NotificationDigestRef(
      seqId: 'n1',
      noteId: 'note1',
      username: '@alice',
    ),
    'n2': const NotificationDigestRef(
      seqId: 'n2',
      noteId: 'note2',
      username: '@bob',
    ),
  };
}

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

  test('notification digest maps sequence ids to note refs', () {
    final prepared = prepareNotificationsForDigest([
      notification(dummyNote.copyWith(id: 'note1', text: 'public text')),
    ]);

    expect(prepared.refs['n1']?.noteId, 'note1');
    expect(prepared.refs['n1']?.username, contains('@'));
  });

  test('notification digest parser resolves structured topics', () {
    final parsed = parseNotificationDigestResponse(
      '{"topics":[{"title":"Mentions https://example.com","summary":"Alice mentioned you","refs":["n1",1,"missing","n1"]}]}',
      digestRefs(),
    );

    expect(parsed, isNotNull);
    expect(parsed!.topics, hasLength(1));
    expect(parsed.topics.single.title, 'Mentions [URL]');
    expect(parsed.topics.single.refs.map((ref) => ref.noteId), ['note1']);
    expect(parsed.fallbackText, isNull);
  });

  test('notification digest parser accepts fenced json', () {
    final parsed = parseNotificationDigestResponse(
      '```json\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\n```',
      digestRefs(),
    );

    expect(parsed?.topics.single.refs.single.noteId, 'note2');
  });

  test('notification digest parser accepts crlf fenced json', () {
    final parsed = parseNotificationDigestResponse(
      '```json\r\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\r\n```',
      digestRefs(),
    );

    expect(parsed?.topics.single.refs.single.noteId, 'note2');
  });

  test('notification digest parser accepts inline fenced json', () {
    for (final response in [
      '```json {"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}```',
      '```json {"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\n```',
      '```json\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}```',
    ]) {
      final parsed = parseNotificationDigestResponse(response, digestRefs());
      expect(parsed?.topics.single.refs.single.noteId, 'note2');
    }
  });

  test('notification digest parser keeps single-line fenced prose', () {
    final parsed = parseNotificationDigestResponse('```None.```', digestRefs());

    expect(parsed?.topics, isEmpty);
    expect(parsed?.fallbackText, 'None.');
    expect(
      parseNotificationDigestResponse('```response```', digestRefs()),
      isNull,
    );
  });

  test('notification digest parser keeps text after a closing fence', () {
    for (final response in [
      '```json\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\n``` 補足です',
      '```json\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\n```\n補足です',
      '```json\r\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\r\n```\r\n補足です',
    ]) {
      final parsed = parseNotificationDigestResponse(response, digestRefs());

      expect(parsed?.topics.single.title, 'Topic');
      expect(parsed?.fallbackText, '補足です');
    }
  });

  test('notification digest parser strips only fence info strings', () {
    final multiline = parseNotificationDigestResponse(
      '```json{\n"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]\n}\n```',
      digestRefs(),
    );
    expect(multiline?.topics.single.refs.single.noteId, 'note2');

    expect(
      parseNotificationDigestResponse(
        '```response{"topics":[]}\n```',
        digestRefs(),
      )?.topics,
      isEmpty,
    );

    final naturalLanguage = parseNotificationDigestResponse(
      '```GPU was the main topic\n[]\n```',
      digestRefs(),
    );
    expect(naturalLanguage?.fallbackText, 'GPU was the main topic');
  });

  test('notification digest parser strips custom labels from multiline digest json', () {
    final parsed = parseNotificationDigestResponse(
      '```response{\n"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]\n}\n```',
      digestRefs(),
    );

    expect(parsed?.topics.single.refs.single.noteId, 'note2');
  });

  test(
    'notification digest parser uses a digest block after an unrelated block',
    () {
      final parsed = parseNotificationDigestResponse(
        '```\n[]\n```\n```json\n{"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}\n```',
        digestRefs(),
      );

      expect(parsed?.topics.single.refs.single.noteId, 'note2');
    },
  );

  test(
    'notification digest parser keeps trailing text after an inline fence',
    () {
      final parsed = parseNotificationDigestResponse(
        '```json {"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}``` 補足です',
        digestRefs(),
      );

      expect(parsed?.topics.single.refs.single.noteId, 'note2');
      expect(parsed?.fallbackText, '補足です');

      final withBackticksInTrailing = parseNotificationDigestResponse(
        '```json {"topics":[{"title":"Topic","summary":"Summary","refs":["n2"]}]}``` 補足 ``` です',
        digestRefs(),
      );

      expect(
        withBackticksInTrailing?.topics.single.refs.single.noteId,
        'note2',
      );
      expect(withBackticksInTrailing?.fallbackText, contains('補足'));
      expect(withBackticksInTrailing?.fallbackText, contains('です'));
    },
  );

  test(
    'notification digest parser allows backticks inside inline json strings',
    () {
      for (final response in [
        '```json {"topics":[{"title":"```","summary":"Summary","refs":["n2"]}]}\n```',
        '```json {"topics":[{"title":"```","summary":"Summary","refs":["n2"]}]}```',
      ]) {
        final parsed = parseNotificationDigestResponse(response, digestRefs());

        expect(parsed?.topics.single.title, '```');
        expect(parsed?.topics.single.refs.single.noteId, 'note2');
      }
    },
  );

  test(
    'notification digest parser keeps prose outside multiple fenced blocks',
    () {
      final parsed = parseNotificationDigestResponse(
        '```\n[]\n```\n要約です。\n```\n(参考)\n```',
        digestRefs(),
      );

      expect(parsed?.topics, isEmpty);
      expect(parsed?.fallbackText, contains('要約です。'));
      expect(parsed?.fallbackText, contains('(参考)'));
    },
  );

  test('notification digest parser rejects malformed digest schema', () {
    expect(
      parseNotificationDigestResponse('{"topics":"invalid"}', digestRefs()),
      isNull,
    );
    expect(
      parseNotificationDigestResponse(
        '{"topics":[{"title":"","summary":"","refs":[]}]}',
        digestRefs(),
      ),
      isNull,
    );
  });

  test('notification digest parser rejects sole json without topics', () {
    for (final response in ['{}', '{"unrelated":true}', '[]']) {
      expect(parseNotificationDigestResponse(response, digestRefs()), isNull);
    }
  });

  test('notification digest parser rejects json primitives', () {
    for (final response in ['null', 'true', '42', '"要約"']) {
      expect(parseNotificationDigestResponse(response, digestRefs()), isNull);
    }
  });

  test('notification digest parser keeps prose as fallback text', () {
    final parsed = parseNotificationDigestResponse(
      '通知は特にありません https://example.com',
      digestRefs(),
    );

    expect(parsed, isNotNull);
    expect(parsed!.topics, isEmpty);
    expect(parsed.fallbackText, '通知は特にありません [URL]');
  });

  test(
    'notification digest parser ignores unrelated json beside a valid envelope',
    () {
      final parsed = parseNotificationDigestResponse(
        '{"topics":[{"title":"Topic","summary":"Summary","refs":["n1"]}]} {"unrelated":true}',
        digestRefs(),
      );

      expect(parsed?.topics.single.title, 'Topic');
    },
  );

  test('notification digest parser prefers prose over embedded json', () {
    final parsed = parseNotificationDigestResponse(
      '結果です: {"topics":[{"title":"Topic","summary":"Summary","refs":["n1"]}]}',
      digestRefs(),
    );

    expect(parsed, isNotNull);
    expect(parsed!.topics, isEmpty);
    expect(parsed.fallbackText, contains('結果です'));
  });
}
