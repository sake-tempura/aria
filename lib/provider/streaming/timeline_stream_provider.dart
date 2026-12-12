import 'dart:async';
import 'dart:convert';

import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/streaming/incoming_message.dart';
import '../../model/streaming/main_event.dart';
import '../../model/tab_settings.dart';
import '../../model/tab_type.dart';
import '../../util/custom_timeline_filter.dart';
import '../../util/provider_disposed.dart';
import '../api/i_notifier_provider.dart';
import '../notes_notifier_provider.dart';
import 'incoming_message_provider.dart';
import 'main_stream_provider.dart';
import 'web_socket_channel_provider.dart';

part 'timeline_stream_provider.g.dart';

@riverpod
FutureOr<String> _timelineStreamConnection(
  Ref ref,
  TabSettings tabSettings,
) async {
  final id = tabSettings.id ?? tabSettings.tabType.toString();
  switch (tabSettings.tabType) {
    case TabType.homeTimeline ||
        TabType.localTimeline ||
        TabType.hybridTimeline ||
        TabType.globalTimeline ||
        TabType.roleTimeline ||
        TabType.userList ||
        TabType.antenna ||
        TabType.channel ||
        TabType.hashtag:
      final webSocketChannel = (await futureOrNullOnProviderDisposed(
        ref.watch(webSocketChannelProvider(tabSettings.account).future),
      ))?.$1;
      if (webSocketChannel == null || !ref.mounted) {
        return id;
      }
      webSocketChannel.sink.add(
        jsonEncode({
          'type': 'connect',
          'body': {
            'channel': tabSettings.tabType.name,
            'id': id,
            'params': {
              if (!tabSettings.withRenotes) 'withRenotes': false,
              if (tabSettings.withReplies) 'withReplies': true,
              if (tabSettings.withFiles) 'withFiles': true,
              'roleId': ?tabSettings.roleId,
              'channelId': ?tabSettings.channelId,
              'listId': ?tabSettings.listId,
              'antennaId': ?tabSettings.antennaId,
              if (tabSettings.hashtag case final hashtag?)
                'q': [
                  [hashtag],
                ],
            },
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
    case TabType.mention ||
        TabType.direct ||
        TabType.user ||
        TabType.notifications:
      break;
    case TabType.customTimeline:
      final webSocketChannel = (await futureOrNullOnProviderDisposed(
        ref.watch(webSocketChannelProvider(tabSettings.account).future),
      ))?.$1;
      if (webSocketChannel == null || !ref.mounted) {
        return id;
      }
      final request =
          tabSettings.customTimeline ??
          const NotesCustomTimelineRequest(useHome: true);
      final connectionIds = <String>[];
      void connect(String channel, String suffix, Map<String, dynamic> params) {
        final connectionId = '$id:$suffix';
        connectionIds.add(connectionId);
        webSocketChannel.sink.add(
          jsonEncode({
            'type': 'connect',
            'body': {'channel': channel, 'id': connectionId, 'params': params},
          }),
        );
      }

      final renoteFilter = request.renoteFilter ?? CustomTimelineFilter.all;
      final replyFilter =
          request.replyFilter ?? CustomTimelineReplyFilter.include;
      final fileFilter = request.fileFilter ?? CustomTimelineFilter.all;
      final params = <String, dynamic>{
        'withRenotes': renoteFilter != CustomTimelineFilter.exclude,
        if (fileFilter == CustomTimelineFilter.only) 'withFiles': true,
      };
      final withReplies = replyFilter != CustomTimelineReplyFilter.exclude;
      final policies = ref
          .watch(iNotifierProvider(tabSettings.account))
          .value
          ?.policies;
      final ltlAvailable = policies?.ltlAvailable ?? true;
      final gtlAvailable = policies?.gtlAvailable ?? true;
      final useSocial = request.useSocial && ltlAvailable;
      if (useSocial) {
        connect('hybridTimeline', 'social', {
          ...params,
          'withReplies': withReplies,
        });
      } else {
        if (request.useHome) {
          connect('homeTimeline', 'home', {
            ...params,
            'withReplies': withReplies,
          });
        }
        if (request.useLocal && ltlAvailable) {
          connect('localTimeline', 'local', {
            ...params,
            'withReplies': withReplies,
          });
        }
      }
      if (request.useGlobal && gtlAvailable) {
        connect('globalTimeline', 'global', params);
      }
      for (final listId in request.listIds) {
        connect('userList', 'list:$listId', {
          ...params,
          'listId': listId,
          'withReplies': withReplies,
        });
      }
      for (final relayId in request.relayIds) {
        connect('relayTimeline', 'relay:$relayId', {'relayId': relayId});
      }
      ref.onDispose(() {
        try {
          if (webSocketChannel.closeCode == null) {
            for (final connectionId in connectionIds) {
              webSocketChannel.sink.add(
                jsonEncode({
                  'type': 'disconnect',
                  'body': {'id': connectionId},
                }),
              );
            }
          }
        } catch (_) {}
      });
    case TabType.custom:
      if (tabSettings case TabSettings(:final streamingChannel?)) {
        final webSocketChannel = (await futureOrNullOnProviderDisposed(
          ref.watch(webSocketChannelProvider(tabSettings.account).future),
        ))?.$1;
        if (webSocketChannel == null || !ref.mounted) {
          return id;
        }
        webSocketChannel.sink.add(
          jsonEncode({
            'type': 'connect',
            'body': {
              'channel': streamingChannel,
              'id': id,
              'params': {
                if (!tabSettings.withRenotes) 'withRenotes': false,
                if (tabSettings.withReplies) 'withReplies': true,
                if (tabSettings.withFiles) 'withFiles': true,
                ...?tabSettings.parameters,
              },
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
      }
  }
  return id;
}

@riverpod
Stream<Note> timelineStream(Ref ref, TabSettings tabSettings) async* {
  final controller = StreamController<Note>();
  ref.onDispose(controller.close);
  switch (tabSettings.tabType) {
    case TabType.homeTimeline ||
        TabType.localTimeline ||
        TabType.hybridTimeline ||
        TabType.globalTimeline ||
        TabType.roleTimeline ||
        TabType.userList ||
        TabType.antenna ||
        TabType.hashtag ||
        TabType.channel ||
        TabType.customTimeline ||
        TabType.custom:
      final id = await futureOrNullOnProviderDisposed(
        ref.watch(_timelineStreamConnectionProvider(tabSettings).future),
      );
      if (id == null || !ref.mounted) {
        return;
      }
      final seenNoteIds = <String>{};
      ref.listen(incomingMessageProvider(tabSettings.account), (prev, next) {
        if (!ref.mounted || controller.isClosed) {
          return;
        }
        if (next case AsyncData(value: final message)) {
          if (prev?.value != message) {
            final messageId = message.body['id'];
            final isTargetConnection =
                tabSettings.tabType == TabType.customTimeline
                ? messageId is String && messageId.startsWith('$id:')
                : messageId == id;
            if (message.type == IncomingMessageType.channel &&
                isTargetConnection) {
              if (message.body case {
                'type': 'note',
                'body': final Map<String, dynamic> body,
              }) {
                final note = Note.fromJson(body);
                if (!seenNoteIds.add(note.id)) return;
                final request = tabSettings.customTimeline;
                if (tabSettings.tabType == TabType.customTimeline &&
                    request != null &&
                    !matchesCustomTimelineRequest(note, request)) {
                  return;
                }
                ref
                    .read(notesNotifierProvider(tabSettings.account).notifier)
                    .add(note);
                controller.sink.add(note);
              }
            }
          }
        }
      });
    case TabType.mention || TabType.direct:
      ref.listen(mainStreamProvider(tabSettings.account), (prev, next) {
        if (!ref.mounted || controller.isClosed) {
          return;
        }
        if (next case AsyncData(value: final event)) {
          if (event case Mention(:final note) when prev?.value != event) {
            if (tabSettings.tabType == TabType.mention ||
                note.visibility == NoteVisibility.specified) {
              controller.sink.add(note);
            }
          }
        }
      });
    case TabType.user || TabType.notifications:
  }
  yield* controller.stream;
}
