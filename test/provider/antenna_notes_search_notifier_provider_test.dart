import 'dart:async';

import 'package:aria/model/account.dart';
import 'package:aria/model/tab_settings.dart';
import 'package:aria/provider/antenna_removed_note_ids_notifier_provider.dart';
import 'package:aria/provider/api/antenna_notes_search_notifier_provider.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/provider/api/timeline_notes_notifier_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_note.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');

  ProviderContainer createContainer(Dio dio) {
    return ProviderContainer.test(
      overrides: [
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
    );
  }

  test('requests query and paginates with untilId', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    var firstPageRequests = 0;
    var secondPageRequests = 0;
    dioAdapter.onPost(
      'antennas/notes',
      (server) => server.replyCallback(200, (_) {
        firstPageRequests++;
        return [dummyNote.copyWith(id: 'note1').toJson()];
      }),
      data: {'antennaId': 'antenna', 'query': 'keyword', 'limit': 30},
    );
    dioAdapter.onPost(
      'antennas/notes',
      (server) => server.replyCallback(200, (_) {
        secondPageRequests++;
        return <Map<String, Object?>>[];
      }),
      data: {
        'antennaId': 'antenna',
        'query': 'keyword',
        'untilId': 'note1',
        'limit': 30,
      },
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);
    final provider = antennaNotesSearchNotifierProvider(
      account,
      'antenna',
      'keyword',
    );
    final completed = Completer<void>();
    final subscription = container.listen(provider, (_, next) {
      if ((next.value?.isLastLoaded ?? false) && !completed.isCompleted) {
        completed.complete();
      }
    });
    addTearDown(subscription.close);

    await completed.future;
    final state = container.read(provider).value!;

    expect(firstPageRequests, 1);
    expect(secondPageRequests, 1);
    expect(state.items.map((note) => note.id), ['note1']);
    expect(state.isLastLoaded, isTrue);
  });

  test('removes locally excluded notes from search results', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'antennas/notes',
      (server) => server.reply(200, [
        dummyNote.copyWith(id: 'note1').toJson(),
        dummyNote.copyWith(id: 'note2').toJson(),
      ]),
      data: {'antennaId': 'antenna', 'query': 'keyword', 'limit': 30},
    );
    dioAdapter.onPost(
      'antennas/notes',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {
        'antennaId': 'antenna',
        'query': 'keyword',
        'untilId': 'note2',
        'limit': 30,
      },
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final provider = antennaNotesSearchNotifierProvider(
      account,
      'antenna',
      'keyword',
    );
    final completed = Completer<void>();
    final subscription = container.listen(provider, (_, next) {
      if ((next.value?.isLastLoaded ?? false) && !completed.isCompleted) {
        completed.complete();
      }
    });
    addTearDown(subscription.close);
    await completed.future;
    container
        .read(
          antennaRemovedNoteIdsNotifierProvider(account, 'antenna').notifier,
        )
        .add('note1');

    expect(container.read(provider).value?.items.map((note) => note.id), [
      'note2',
    ]);
  });

  test('removes locally excluded notes from the antenna timeline', () async {
    final dio = Dio();
    final dioAdapter = DioAdapter(dio: dio);
    dioAdapter.onPost(
      'antennas/notes',
      (server) => server.reply(200, [
        dummyNote.copyWith(id: 'note1').toJson(),
        dummyNote.copyWith(id: 'note2').toJson(),
      ]),
      data: {'antennaId': 'antenna', 'limit': 30},
    );
    dioAdapter.onPost(
      'antennas/notes',
      (server) => server.reply(200, <Map<String, Object?>>[]),
      data: {'antennaId': 'antenna', 'untilId': 'note2'},
    );
    final container = createContainer(dio);
    addTearDown(container.dispose);

    final tabSettings = TabSettings.antenna(account, 'antenna');
    final provider = timelineNotesNotifierProvider(tabSettings);
    final completed = Completer<void>();
    final subscription = container.listen(provider, (_, next) {
      if ((next.value?.isLastLoaded ?? false) && !completed.isCompleted) {
        completed.complete();
      }
    });
    addTearDown(subscription.close);
    await completed.future;

    container
        .read(
          antennaRemovedNoteIdsNotifierProvider(account, 'antenna').notifier,
        )
        .add('note1');

    expect(container.read(provider).value?.items.map((note) => note.id), [
      'note2',
    ]);
  });
}
