import 'dart:async';

import 'package:aria/model/account.dart';
import 'package:aria/model/streaming/note_update_event.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/note_notifier_provider.dart';
import 'package:aria/provider/notes_notifier_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_me_detailed.dart';
import '../test_util/dummy_note.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');
  final me = dummyMeDetailed.copyWith(id: 'me');

  ProviderContainer createContainer(Note note, {Dio? dio}) {
    final container = ProviderContainer.test(
      overrides: [
        iNotifierProvider(account).overrideWithBuild((_, _) => me),
        noteNotifierProvider(
          account,
          note.id,
        ).overrideWithBuild((_, _) => note),
        if (dio != null)
          misskeyProvider(account).overrideWithValue(
            Misskey(serverUrl: Uri.https(account.host), dio: dio),
          ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('streaming reaction updates myReactions for a remote custom emoji', () {
    final note = dummyNote.copyWith(
      id: 'note',
      reactions: {},
      myReactions: const [':emoji@.:'],
      myReaction: ':emoji@.:',
    );
    final container = createContainer(note);

    container
        .read(notesNotifierProvider(account).notifier)
        .addReaction(
          'note',
          const Reacted(reaction: ':remote@misskey2.tld:', userId: 'me'),
        );

    final updated = container.read(noteNotifierProvider(account, 'note'));
    expect(updated?.reactions[':remote@misskey2.tld:'], 1);
    expect(updated?.myReactions, [':emoji@.:', ':remote@misskey2.tld:']);
    expect(updated?.myReaction, ':remote@misskey2.tld:');
  });

  test('streaming reaction ignores duplicate local reaction host variants', () {
    final note = dummyNote.copyWith(
      id: 'note',
      reactions: {':emoji@.:': 1},
      reactionCount: 1,
      myReaction: ':emoji:',
    );
    final container = createContainer(note);

    container
        .read(notesNotifierProvider(account).notifier)
        .addReaction(
          'note',
          const Reacted(reaction: ':emoji@.:', userId: 'me'),
        );

    final updated = container.read(noteNotifierProvider(account, 'note'));
    expect(updated?.reactions[':emoji@.:'], 1);
    expect(updated?.reactionCount, 1);
  });

  test('streaming unreact ignores an already removed reaction', () {
    final note = dummyNote.copyWith(
      id: 'note',
      reactions: {':emoji@.:': 1, ':remote@misskey2.tld:': 1},
      reactionCount: 2,
      myReaction: ':remote@misskey2.tld:',
      myReactions: const [':remote@misskey2.tld:'],
    );
    final container = createContainer(note);

    container
        .read(notesNotifierProvider(account).notifier)
        .removeReaction(
          'note',
          const Unreacted(reaction: ':emoji@.:', userId: 'me'),
        );

    final updated = container.read(noteNotifierProvider(account, 'note'));
    expect(updated?.reactions[':emoji@.:'], 1);
    expect(updated?.reactionCount, 2);
    expect(updated?.myReactions, [':remote@misskey2.tld:']);
  });

  test(
    'unreact optimistically removes a matching local host variant',
    () async {
      final note = dummyNote.copyWith(
        id: 'note',
        reactions: {':emoji:': 1},
        reactionCount: 1,
        myReaction: ':emoji@.:',
        myReactions: const [':emoji@.:'],
      );
      final dio = Dio();
      final showRequested = Completer<void>();
      final showCompleter = Completer<void>();
      Object? deleteRequestData;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (options.path.endsWith('notes/reactions/delete')) {
              deleteRequestData = options.data;
              handler.resolve(
                Response(requestOptions: options, statusCode: 200),
              );
            } else if (options.path.endsWith('notes/show')) {
              if (!showRequested.isCompleted) showRequested.complete();
              await showCompleter.future;
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: note
                      .copyWith(
                        reactions: {},
                        reactionCount: 0,
                        myReaction: null,
                        myReactions: null,
                      )
                      .toJson(),
                ),
              );
            } else {
              handler.reject(
                DioException(
                  requestOptions: options,
                  error: 'Unexpected request: ${options.path}',
                ),
              );
            }
          },
        ),
      );
      final container = createContainer(note, dio: dio);

      final future = container
          .read(notesNotifierProvider(account).notifier)
          .unreact('note', reaction: ':emoji@.:');
      await showRequested.future;

      final optimistic = container.read(noteNotifierProvider(account, 'note'));
      expect(deleteRequestData, {'noteId': 'note', 'reaction': ':emoji@.:'});
      expect(optimistic?.reactions, isEmpty);
      expect(optimistic?.reactionCount, 0);
      expect(optimistic?.myReactions, isNull);

      showCompleter.complete();
      await future;
    },
  );

  test('streaming unreact removes only the matching reaction', () {
    final note = dummyNote.copyWith(
      id: 'note',
      reactions: {':emoji:': 1, ':remote@misskey2.tld:': 1},
      reactionCount: 2,
      myReaction: ':remote@misskey2.tld:',
      myReactions: const [':emoji:', ':remote@misskey2.tld:'],
    );
    final container = createContainer(note);

    container
        .read(notesNotifierProvider(account).notifier)
        .removeReaction(
          'note',
          const Unreacted(reaction: ':emoji@.:', userId: 'me'),
        );

    final updated = container.read(noteNotifierProvider(account, 'note'));
    expect(updated?.reactions, {':remote@misskey2.tld:': 1});
    expect(updated?.reactionCount, 1);
    expect(updated?.myReactions, [':remote@misskey2.tld:']);
    expect(updated?.myReaction, ':remote@misskey2.tld:');
  });
}
