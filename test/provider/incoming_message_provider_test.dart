import 'dart:io';

import 'package:aria/model/account.dart';
import 'package:aria/provider/streaming/incoming_message_provider.dart';
import 'package:aria/provider/streaming/web_socket_channel_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:web_socket_channel/io.dart';

void main() {
  test('recreates the websocket after the stream completes', () async {
    const account = Account(host: 'misskey.tld', username: 'testuser');
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var connectionCount = 0;
    final sockets = <WebSocket>[];
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      sockets.add(socket);
      connectionCount++;
      if (connectionCount == 1) {
        await socket.close();
      }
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
    addTearDown(container.dispose);
    final subscription = container.listen(
      incomingMessageProvider(account),
      (_, _) {},
    );
    addTearDown(subscription.close);

    final stopwatch = Stopwatch()..start();
    while (connectionCount < 2 &&
        stopwatch.elapsed < const Duration(seconds: 3)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    expect(connectionCount, 2);
  });
}
