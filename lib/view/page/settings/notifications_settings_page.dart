import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:unifiedpush/unifiedpush.dart';
import 'package:unifiedpush_ui/unifiedpush_ui.dart';
import 'package:webpush_encryption/webpush_encryption.dart';

import '../../../constant/max_content_width.dart';
import '../../../constant/web_push_proxy_url.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/i_notifier_provider.dart';
import '../../../provider/api/lists_notifier_provider.dart';
import '../../../provider/api/meta_notifier_provider.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../provider/apns_push_connector_provider.dart';
import '../../../provider/apns_token_provider.dart';
import '../../../provider/push_subscription_notifier_provider.dart';
import '../../../provider/unified_push_endpoint_notifier_provider.dart';
import '../../../provider/user_ids_notifier_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/notification_receive_config.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../dialog/message_dialog.dart';
import '../../dialog/sw_register_dialog.dart';
import '../../widget/account_settings_scaffold.dart';

class const NotificationsSettingsPage({
  super.key,
  required final Account account,
}) extends ConsumerWidget {
  String _notificationTypeLabel(String type) {
    final types = t.misskey.notification_.types_;
    return switch (type) {
      'follow' => types.follow,
      'unfollow' => t.aria.notificationUnfollow,
      'mention' => types.mention,
      'reply' => types.reply,
      'renote' => types.renote,
      'quote' => types.quote,
      'reaction' => types.reaction,
      'pollEnded' => types.pollEnded,
      'scheduledNotePosted' => types.scheduledNotePosted,
      'scheduledNotePostFailed' => types.scheduledNotePostFailed,
      'receiveFollowRequest' => types.receiveFollowRequest,
      'blocked' => t.aria.notificationBlocked,
      'unblocked' => t.aria.notificationUnblocked,
      'app' => types.app,
      'chatRoomInvitationReceived' => types.chatRoomInvitationReceived,
      'achievementEarned' => types.achievementEarned,
      'login' => types.login,
      'createToken' => types.createToken,
      'llmModerationQueue' => t.aria.notificationLlmModerationQueue,
      'llmJobCompleted' => t.aria.notificationLlmJobCompleted,
      _ => type,
    };
  }

  String _receiveConfigSummary(
    NotificationRecieveConfig? config,
    List<UsersList> userLists,
  ) {
    return switch (config?.type) {
      'never' => t.misskey.none,
      'following' => t.misskey.following,
      'follower' => t.misskey.followers,
      'mutualFollow' => t.misskey.mutualFollow,
      'followingOrFollower' => t.misskey.followingOrFollower,
      'list' =>
        userLists
                .where((list) => list.id == config?.userListId)
                .map((list) => list.name)
                .firstOrNull ??
            t.misskey.userList,
      _ => t.misskey.all,
    };
  }

  Future<void> _editNotificationReceiveConfig(
    BuildContext context,
    WidgetRef ref, {
    required String type,
    required NotificationRecieveConfig? current,
    required List<UsersList> userLists,
  }) async {
    const allTypes = [
      'all',
      'following',
      'follower',
      'mutualFollow',
      'followingOrFollower',
      'list',
      'never',
    ];
    final allowedTypes = onOffNotificationReceiveTypes.contains(type)
        ? const ['all', 'never']
        : allTypes;
    final initialType = allowedTypes.contains(current?.type)
        ? current!.type
        : 'all';
    var selectedType = initialType;
    var selectedListId = current?.type == 'list' ? current?.userListId : null;

    final result = await showDialog<NotificationRecieveConfig>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(_notificationTypeLabel(type)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioGroup<String>(
                  groupValue: selectedType,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedType = value);
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final value in allowedTypes)
                        RadioListTile<String>(
                          title: Text(switch (value) {
                            'never' => t.misskey.none,
                            'following' => t.misskey.following,
                            'follower' => t.misskey.followers,
                            'mutualFollow' => t.misskey.mutualFollow,
                            'followingOrFollower' =>
                              t.misskey.followingOrFollower,
                            'list' => t.misskey.userList,
                            _ => t.misskey.all,
                          }),
                          value: value,
                        ),
                    ],
                  ),
                ),
                if (selectedType == 'list')
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: DropdownButtonFormField<String>(
                      initialValue:
                          userLists.any((list) => list.id == selectedListId)
                          ? selectedListId
                          : null,
                      decoration: InputDecoration(
                        labelText: t.misskey.userList,
                      ),
                      items: [
                        for (final list in userLists)
                          DropdownMenuItem(
                            value: list.id,
                            child: Text(list.name ?? list.id),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => selectedListId = value),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t.misskey.cancel),
            ),
            FilledButton(
              onPressed:
                  selectedType == 'list' &&
                      !userLists.any((list) => list.id == selectedListId)
                  ? null
                  : () => Navigator.of(context).pop(
                      NotificationRecieveConfig(
                        type: selectedType,
                        userListId: selectedType == 'list'
                            ? selectedListId
                            : null,
                      ),
                    ),
              child: Text(t.misskey.save),
            ),
          ],
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    await futureWithDialog(
      context,
      ref
          .read(iNotifierProvider(account).notifier)
          .setNotificationReceiveConfig(type, result)
          .then((_) => ()),
    );
  }

  Future<void> _postNotificationEndpoint(
    BuildContext context,
    WidgetRef ref,
    String endpoint,
  ) {
    return futureWithDialog(
      context,
      ref
          .read(misskeyProvider(account))
          .apiService
          .post<void>(endpoint, <String, dynamic>{}),
    );
  }

  Future<void> _flushNotifications(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirm(
      context,
      message: t.misskey.resetAreYouSure,
    );
    if (!confirmed || !context.mounted) return;
    await _postNotificationEndpoint(context, ref, 'notifications/flush');
  }

  Future<void> _subscribe(WidgetRef ref) async {
    final String endpoint;
    ({String auth, String publicKey})? publicKeySet;

    // Request permissions and get the endpoint and the token.
    if (defaultTargetPlatform == TargetPlatform.android) {
      final result = await futureWithDialog(
        ref.context,
        FlutterLocalNotificationsPlugin()
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission(),
      );
      if (!ref.context.mounted) return;
      if (!(result ?? false)) {
        await showMessageDialog(ref.context, t.misskey.permissionDeniedError);
        return;
      }

      final meta = await futureWithDialog(
        ref.context,
        ref.read(metaNotifierProvider(account.host).future),
      );
      if (meta == null) return;

      if (!ref.context.mounted) return;
      final instances = [account.toString()];
      await UnifiedPushUi(
        context: ref.context,
        instances: instances,
        unifiedPushFunctions: _UnifiedPushFunctions(vapid: meta.swPublickey),
        showNoDistribDialog: true,
        onNoDistribDialogDismissed: () {},
      ).registerAppWithDialog();
      if (!ref.context.mounted) return;
      final completer = Completer<PushEndpoint>();
      final sub = ref.listenManual(
        unifiedPushEndpointNotifierProvider(account.toString()),
        (_, endpoint) => endpoint != null ? completer.complete(endpoint) : null,
        fireImmediately: true,
      );
      final unifiedPushEndpoint = await futureWithDialog(
        ref.context,
        completer.future.timeout(const Duration(seconds: 10)),
      );
      sub.close();
      if (unifiedPushEndpoint == null) return;
      endpoint = unifiedPushEndpoint.url;
      if (unifiedPushEndpoint.pubKeySet case final pubKeySet?) {
        publicKeySet = (auth: pubKeySet.auth, publicKey: pubKeySet.pubKey);
      }
    } else {
      final connector = ref.read(apnsPushConnectorProvider);
      final result = await futureWithDialog(
        ref.context,
        connector.requestNotificationPermissions(),
      );
      if (!ref.context.mounted) return;
      if (!(result ?? false)) {
        await showMessageDialog(ref.context, t.misskey.permissionDeniedError);
        return;
      }

      final sub = ref.listenManual(apnsTokenProvider, (_, _) {});
      final apnsToken = await futureWithDialog(
        ref.context,
        ref.read(apnsTokenProvider.future).timeout(const Duration(seconds: 10)),
      );
      sub.close();
      if (apnsToken == null) return;
      endpoint = '$webPushProxyUrl/apns/$account/$apnsToken';
    }

    WebPushKeySet? keySet;
    if (publicKeySet == null) {
      keySet = await WebPushKeySet.newKeyPair();
      publicKeySet = (
        auth: keySet.publicKey.auth,
        publicKey: keySet.publicKey.p256dh,
      );
    }
    final request = SwRegisterRequest(
      endpoint: endpoint,
      auth: publicKeySet.auth,
      publickey: publicKeySet.publicKey,
    );
    if (!ref.context.mounted) return;

    // Register the endpoint and keys to the Misskey server.
    final response = await showDialog<SwRegisterResponse>(
      context: ref.context,
      builder: (context) =>
          SwRegisterDialog(account: account, request: request),
    );
    if (!ref.context.mounted || response == null) {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await UnifiedPush.unregister(account.toString());
        ref
            .read(
              unifiedPushEndpointNotifierProvider(account.toString()).notifier,
            )
            .remove();
      }
      return;
    }

    // Subscribe and save the endpoint.
    await futureWithDialog(
      ref.context,
      ref
          .read(pushSubscriptionNotifierProvider(account).notifier)
          .subscribe(
            publicKeySet: publicKeySet,
            keySet: keySet,
            response: response,
          ),
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await flutterLocalNotificationsPlugin?.createNotificationChannelGroup(
        AndroidNotificationChannelGroup(account.toString(), account.toString()),
      );
    }
  }

  Future<void> _unsubscribe(WidgetRef ref) {
    return futureWithDialog(
      ref.context,
      ref
          .read(pushSubscriptionNotifierProvider(account).notifier)
          .unsubscribe(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    final endpoint = ref.watch(pushSubscriptionNotifierProvider(account));
    final userLists =
        ref.watch(listsNotifierProvider(account)).value ?? const <UsersList>[];
    final meta = ref.watch(metaNotifierProvider(account.host)).value;
    final isPushNotificationSupported = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => meta?.swPublickey != null,
      _ => false,
    };
    final theme = Theme.of(context);

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(title: Text(t.misskey.notifications)),
      body: ListView(
        children: [
          const SizedBox(height: 16.0),
          if (i != null) ...[
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  t.misskey.notificationRecieveConfig,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: Column(
                  children: [
                    for (final (index, type)
                        in configurableNotificationReceiveTypes.indexed)
                      Builder(
                        builder: (context) {
                          final config = notificationReceiveConfigFor(
                            i.notificationRecieveConfig,
                            type,
                          );
                          return ListTile(
                            title: Text(_notificationTypeLabel(type)),
                            subtitle: Text(
                              _receiveConfigSummary(config, userLists),
                            ),
                            trailing: const Icon(Icons.navigate_next),
                            onTap: () => _editNotificationReceiveConfig(
                              context,
                              ref,
                              type: type,
                              current: config,
                              userLists: userLists,
                            ),
                            tileColor: theme.colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: index == 0
                                    ? const Radius.circular(8.0)
                                    : Radius.zero,
                                bottom:
                                    index ==
                                        configurableNotificationReceiveTypes
                                                .length -
                                            1
                                    ? const Radius.circular(8.0)
                                    : Radius.zero,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16.0),
          ],
          if (i != null) ...[
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.done_all),
                      title: Text(t.misskey.markAsReadAllNotifications),
                      onTap: () => _postNotificationEndpoint(
                        context,
                        ref,
                        'notifications/mark-all-as-read',
                      ),
                      tileColor: theme.colorScheme.surface,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(8.0),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.notifications_outlined),
                      title: Text(t.misskey.notification_.sendTestNotification),
                      onTap: () => _postNotificationEndpoint(
                        context,
                        ref,
                        'notifications/test-notification',
                      ),
                      tileColor: theme.colorScheme.surface,
                    ),
                    ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(t.misskey.notification_.flushNotification),
                      onTap: () => _flushNotifications(context, ref),
                      tileColor: theme.colorScheme.surface,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(8.0),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16.0),
          ],
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8.0),
              width: maxContentWidth,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                t.misskey.pushNotification,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8.0),
              width: maxContentWidth,
              child: SwitchListTile(
                title: Text(t.misskey.subscribePushNotification),
                value: endpoint != null,
                onChanged: endpoint != null
                    ? (_) => _unsubscribe(ref)
                    : i != null && isPushNotificationSupported
                    ? (_) async {
                        await ref
                            .read(userIdsNotifierProvider.notifier)
                            .add(account, i.id);
                        await _subscribe(ref);
                      }
                    : null,
                tileColor: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(8.0),
                    bottom: Radius.circular(switch (defaultTargetPlatform) {
                      TargetPlatform.android || TargetPlatform.iOS => 0.0,
                      _ => 8.0,
                    }),
                  ),
                ),
              ),
            ),
          ),

          if (defaultTargetPlatform
              case TargetPlatform.android || TargetPlatform.iOS)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.openNotificationSettings),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () => AppSettings.openAppSettings(
                    type: AppSettingsType.notification,
                  ),
                  tileColor: theme.colorScheme.surface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(8.0),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      selectedDestination: AccountSettingsDestination.notifications,
    );
  }
}

class const _UnifiedPushFunctions({final String? vapid})
    implements UnifiedPushFunctions {
  @override
  Future<String?> getDistributor() {
    return UnifiedPush.getDistributor();
  }

  @override
  Future<List<String>> getDistributors() {
    return UnifiedPush.getDistributors();
  }

  @override
  Future<void> registerApp(String instance) {
    return UnifiedPush.register(instance: instance, vapid: vapid);
  }

  @override
  Future<void> saveDistributor(String distributor) {
    return UnifiedPush.saveDistributor(distributor);
  }
}
