import 'dart:async';
import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/streaming/incoming_message.dart';
import '../../model/streaming/note_update_event.dart';
import '../../util/provider_disposed.dart';
import 'incoming_message_provider.dart';
import 'web_socket_channel_provider.dart';

part 'note_update_event_provider.g.dart';

@riverpod
FutureOr<String> _noteSubscription(
  Ref ref,
  Account account,
  String noteId,
) async {
  final webSocketChannel = (await futureOrNullOnProviderDisposed(
    ref.watch(webSocketChannelProvider(account).future),
  ))?.$1;
  if (webSocketChannel == null || !ref.mounted) {
    return noteId;
  }
  webSocketChannel.sink.add(
    jsonEncode({
      'type': 's',
      'body': {'id': noteId},
    }),
  );
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(seconds: 10), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() {
    timer?.cancel();
    try {
      if (webSocketChannel.closeCode == null) {
        webSocketChannel.sink.add(
          jsonEncode({
            'type': 'un',
            'body': {'id': noteId},
          }),
        );
      }
    } catch (_) {}
  });
  return noteId;
}

@riverpod
Stream<NoteUpdateEvent> noteUpdateEvent(
  Ref ref,
  Account account,
  String noteId,
) async* {
  if (!ref.mounted) {
    return;
  }
  final id = await futureOrNullOnProviderDisposed(
    ref.watch(_noteSubscriptionProvider(account, noteId).future),
  );
  if (id == null || !ref.mounted) {
    return;
  }
  final controller = StreamController<NoteUpdateEvent>();
  ref.onDispose(controller.close);
  ref.listen(incomingMessageProvider(account), (prev, next) {
    if (!ref.mounted || controller.isClosed) {
      return;
    }
    if (next case AsyncData(value: final message)) {
      if (message.type == IncomingMessageType.noteUpdated &&
          message.body['id'] == id) {
        switch (message.body) {
          case {'type': 'reacted', 'body': final Map<String, dynamic> body}:
            controller.sink.add(Reacted.fromJson(body));
          case {'type': 'unreacted', 'body': final Map<String, dynamic> body}:
            controller.sink.add(Unreacted.fromJson(body));
          case {'type': 'deleted', 'body': final Map<String, dynamic> body}:
            controller.sink.add(Deleted.fromJson(body));
          case {'type': 'pollVoted', 'body': final Map<String, dynamic> body}:
            controller.sink.add(PollVoted.fromJson(body));
          case {'type': 'updated', 'body': final Map<String, dynamic> body}:
            controller.sink.add(Updated.fromJson(body));
        }
      }
    }
  });
  yield* controller.stream;
}
