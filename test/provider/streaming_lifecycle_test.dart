import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aria/model/account.dart';
import 'package:aria/model/tab_settings.dart';
import 'package:aria/model/tab_type.dart';
import 'package:aria/provider/api/timeline_notes_notifier_provider.dart';
import 'package:aria/provider/isar_provider.dart';
import 'package:aria/provider/local_note_drafts_notifier_provider.dart';
import 'package:aria/provider/server_url_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/provider/streaming/broadcast_provider.dart';
import 'package:aria/provider/streaming/incoming_message_provider.dart';
import 'package:aria/provider/streaming/main_stream_provider.dart';
import 'package:aria/provider/streaming/timeline_stream_provider.dart';
import 'package:aria/provider/streaming/web_socket_channel_provider.dart';
import 'package:aria/provider/timeline_last_viewed_note_id_notifier_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar_community/isar.dart';
import 'package:web_socket_channel/io.dart';

import '../test_util/fake_shared_preferences.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');

  test(
    'stream providers do not connect after listeners are removed before ready',
    () async {
      final messages = <Map<String, dynamic>>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((event) {
          if (event is String) {
            final decoded = jsonDecode(event);
            if (decoded is Map<String, dynamic>) {
              messages.add(decoded);
            }
          }
        });
      });

      final container = ProviderContainer.test(
        overrides: [
          webSocketChannelProvider(account).overrideWith((ref) async {
            final channel = IOWebSocketChannel.connect(
              Uri.parse('ws://127.0.0.1:${server.port}/streaming'),
            );
            ref.onDispose(() {
              unawaited(
                Future(() async {
                  try {
                    await channel.sink.close();
                    await channel.sink.done;
                  } catch (_) {}
                }),
              );
            });
            await channel.ready;
            return (channel, DateTime.now());
          }),
        ],
      );
      addTearDown(container.dispose);
      const tabSettings = TabSettings(
        tabType: TabType.homeTimeline,
        account: account,
      );
      final subscriptions = [
        container.listen(mainStreamProvider(account), (_, _) {}),
        container.listen(timelineStreamProvider(tabSettings), (_, _) {}),
        container.listen(incomingMessageProvider(account), (_, _) {}),
        container.listen(broadcastProvider(account), (_, _) {}),
      ];

      for (final subscription in subscriptions) {
        subscription.close();
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(
        messages.where((message) => message['type'] == 'connect'),
        isEmpty,
      );
    },
  );

  test('disposing the websocket before ready does not throw', () async {
    const guestAccount = Account(host: 'misskey.tld');
    var upgradeStarted = false;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      upgradeStarted = true;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      try {
        final socket = await WebSocketTransformer.upgrade(request);
        await socket.close();
      } catch (_) {}
    });

    final container = ProviderContainer.test(
      overrides: [
        serverUrlNotifierProvider(guestAccount.host)
            .overrideWithValue(Uri.parse('http://127.0.0.1:${server.port}')),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      webSocketChannelProvider(guestAccount),
      (_, _) {},
    );

    await Future<void>.delayed(const Duration(milliseconds: 20));
    subscription.close();
    await Future<void>.delayed(const Duration(milliseconds: 250));

    expect(upgradeStarted, isTrue);
  });

  test(
    'disposing timeline notes before the initial response is a no-op',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        request.response.headers.contentType = ContentType.json;
        request.response.write('[]');
        await request.response.close();
      });

      const guestAccount = Account(host: 'misskey.tld');
      final container = ProviderContainer.test(
        overrides: [
          serverUrlNotifierProvider(guestAccount.host)
              .overrideWithValue(Uri.parse('http://127.0.0.1:${server.port}')),
        ],
      );
      addTearDown(container.dispose);
      const tabSettings = TabSettings(
        tabType: TabType.localTimeline,
        account: guestAccount,
      );
      final subscription = container.listen(
        timelineNotesNotifierProvider(tabSettings),
        (_, _) {},
      );

      subscription.close();
      await Future<void>.delayed(const Duration(milliseconds: 250));
    },
  );

  test('disposing note drafts before Isar resolves is a no-op', () async {
    final isarCompleter = Completer<Isar>();
    final container = ProviderContainer.test(
      overrides: [isarProvider.overrideWith((ref) => isarCompleter.future)],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(
      localNoteDraftsNotifierProvider,
      (_, _) {},
    );

    subscription.close();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    isarCompleter.complete(_FakeIsar());
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });

  test('saving a disposed last-viewed notifier is a no-op', () async {
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
      ],
    );
    addTearDown(container.dispose);
    const tabSettings = TabSettings(
      id: 'tab-id',
      tabType: TabType.homeTimeline,
      account: account,
    );
    final provider = timelineLastViewedNoteIdNotifierProvider(tabSettings);
    final subscription = container.listen(provider, (_, _) {});
    final notifier = container.read(provider.notifier);
    subscription.close();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    notifier.save('note-id');
  });
}

class _FakeIsar extends Fake implements Isar;
