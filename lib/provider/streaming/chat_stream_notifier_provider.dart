import 'dart:async';
import 'dart:convert';

import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/streaming/chat_event.dart';
import '../../model/streaming/incoming_message.dart';
import '../../util/provider_disposed.dart';
import 'incoming_message_provider.dart';
import 'web_socket_channel_provider.dart';

part 'chat_stream_notifier_provider.g.dart';

@riverpod
FutureOr<String> _chatStreamConnection(
  Ref ref,
  Account account, {
  String? userId,
  String? roomId,
}) async {
  final webSocketChannel = (await futureOrNullOnProviderDisposed(
    ref.watch(webSocketChannelProvider(account).future),
  ))?.$1;
  final id = 'chat/${userId ?? roomId}';
  if (webSocketChannel == null || !ref.mounted) {
    return id;
  }
  webSocketChannel.sink.add(
    jsonEncode({
      'type': 'connect',
      'body': {
        'channel': userId != null ? 'chatUser' : 'chatRoom',
        'id': id,
        'params': {'otherId': ?userId, 'roomId': ?roomId},
      },
    }),
  );
  ref.onDispose(() {
    try {
      if (webSocketChannel.closeCode == null) {
        webSocketChannel.sink.add(
          jsonEncode({
            'type': 'disconnect',
            'body': {'id': id},
          }),
        );
      }
    } catch (_) {}
  });
  return id;
}

@riverpod
class ChatStreamNotifier extends _$ChatStreamNotifier {
  @override
  Stream<ChatEvent> build(
    Account account, {
    String? userId,
    String? roomId,
  }) async* {
    _id = await futureOrNullOnProviderDisposed(
      ref.watch(
        _chatStreamConnectionProvider(
          account,
          userId: userId,
          roomId: roomId,
        ).future,
      ),
    );
    if (_id == null || !ref.mounted) {
      return;
    }
    final controller = StreamController<ChatEvent>();
    ref.onDispose(controller.close);
    ref.listen(incomingMessageProvider(account), (prev, next) {
      if (!ref.mounted || controller.isClosed) {
        return;
      }
      if (next case AsyncData(value: final message)) {
        if (prev?.value != message) {
          if (message.type == IncomingMessageType.channel &&
              message.body['id'] == _id) {
            switch (message.body) {
              case {'type': 'message', 'body': final Map<String, dynamic> body}:
                final message = ChatMessage.fromJson(body);
                controller.sink.add(Message(message));
              case {'type': 'deleted', 'body': final String messageId}:
                controller.sink.add(Deleted(messageId));
              case {'type': 'react', 'body': final Map<String, dynamic> body}:
                controller.sink.add(React.fromJson(body));
              case {'type': 'unreact', 'body': final Map<String, dynamic> body}:
                controller.sink.add(Unreact.fromJson(body));
            }
          }
        }
      }
    });
    yield* controller.stream;
  }

  String? _id;

  Future<void> read() async {
    if (!ref.mounted) {
      return;
    }
    final webSocketChannel = (await futureOrNullOnProviderDisposed(
      ref.read(webSocketChannelProvider(account).future),
    ))?.$1;
    if (webSocketChannel == null || !ref.mounted) {
      return;
    }
    if (_id case final id?) {
      webSocketChannel.sink.add(
        jsonEncode({
          'type': 'ch',
          'body': {'id': id, 'type': 'read', 'body': null},
        }),
      );
    }
  }
}
