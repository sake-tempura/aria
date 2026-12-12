import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aria/model/account.dart';
import 'package:aria/model/streaming/note_update_event.dart';
import 'package:aria/provider/streaming/note_update_event_provider.dart';
import 'package:aria/provider/streaming/web_socket_channel_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:web_socket_channel/io.dart';

void main() {
  const account = Account(host: 'misskey.tld', username: 'testuser');

  Future<(ProviderContainer, List<WebSocket>)> createContainer({
    Duration upgradeDelay = Duration.zero,
    void Function(Object? message)? onMessage,
    bool disposeWithTest = true,
  }) async {
    final sockets = <WebSocket>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      if (upgradeDelay != Duration.zero) {
        await Future<void>.delayed(upgradeDelay);
      }
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      socket.listen((event) {
        if (event is String) {
          onMessage?.call(jsonDecode(event));
        }
      });
    });

    final container = ProviderContainer.test(
      overrides: [
        webSocketChannelProvider(account).overrideWith((ref) async {
          final channel = IOWebSocketChannel.connect(
            Uri.parse('ws://127.0.0.1:${server.port}/streaming'),
          );
          ref.onDispose(() async {
            await channel.sink.close();
            await channel.sink.done;
          });
          await channel.ready;
          return (channel, DateTime.now());
        }),
      ],
    );
    if (disposeWithTest) {
      addTearDown(container.dispose);
    }
    return (container, sockets);
  }

  test('does not throw when disposed before the stream starts', () async {
    final (container, _) = await createContainer(disposeWithTest: false);

    final subscription = container.listen(
      noteUpdateEventProvider(account, 'note-id'),
      (_, _) {},
    );
    subscription.close();
    container.dispose();

    await Future<void>.delayed(const Duration(milliseconds: 100));
  });

  test(
    'does not subscribe after the listener is removed before ready',
    () async {
      final subscribed = Completer<void>();
      final (container, _) = await createContainer(
        upgradeDelay: const Duration(milliseconds: 100),
        onMessage: (message) {
          if (message is Map<String, dynamic> && message['type'] == 's') {
            subscribed.complete();
          }
        },
      );

      final subscription = container.listen(
        noteUpdateEventProvider(account, 'note-id'),
        (_, _) {},
      );
      subscription.close();

      await expectLater(
        subscribed.future.timeout(const Duration(milliseconds: 300)),
        throwsA(isA<TimeoutException>()),
      );
    },
  );

  test('forwards note update events for the subscribed note', () async {
    final subscribed = Completer<void>();
    final (container, sockets) = await createContainer(
      onMessage: (message) {
        if (message is Map<String, dynamic> && message['type'] == 's') {
          subscribed.complete();
        }
      },
    );

    final events = <NoteUpdateEvent>[];
    final subscription = container.listen(
      noteUpdateEventProvider(account, 'note-id'),
      (_, next) {
        if (next case AsyncData(value: final event)) {
          events.add(event);
        }
      },
    );
    addTearDown(subscription.close);

    await subscribed.future.timeout(const Duration(seconds: 2));
    expect(sockets, hasLength(1));
    sockets.single.add(
      jsonEncode({
        'type': 'noteUpdated',
        'body': {
          'id': 'note-id',
          'type': 'reacted',
          'body': {'reaction': '❤', 'userId': 'user-id'},
        },
      }),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(events, hasLength(1));
    expect(events.single, isA<Reacted>());
  });
}
