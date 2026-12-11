import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/tab_settings.dart';
import '../../model/tempura/llm_settings.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/llm/llm_service_provider.dart';
import '../../provider/llm/llm_settings_notifier_provider.dart';
import '../../provider/tempura_capabilities_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/llm.dart';
import '../../util/notification_digest.dart';
import '../dialog/notification_digest_dialog.dart';
import '../widget/follow_requests_list_view.dart';
import '../widget/notifications_list_view.dart';
import '../widget/timeline_list_view.dart';

class const NotificationsPage({super.key, required final Account account})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    final isLocked = i?.isLocked ?? false;
    final capabilities = ref.watch(tempuraCapabilitiesProvider(account)).value;
    final llmSettings = ref.watch(tempuraLlmSettingsNotifierProvider(account));
    final canUseLlm = canUseLlmMode(llmSettings.mode, capabilities);
    return DefaultTabController(
      length: 3 + (isLocked ? 1 : 0),
      child: Scaffold(
        appBar: AppBar(
          title: Text(t.misskey.notifications),
          actions: [
            if (canUseLlm)
              IconButton(
                tooltip: t.aria.llmNotificationDigest,
                onPressed: () async {
                  final overlayState = Overlay.of(context, rootOverlay: true);
                  final uiContext = overlayState.context;
                  final misskey = ref.read(misskeyProvider(account));
                  final llmService = ref.read(
                    tempuraLlmServiceProvider(account),
                  );
                  final notifications = await futureWithDialog(
                    uiContext,
                    misskey.i
                        .notifications(
                          const INotificationsRequest(
                            limit: notificationDigestLimit,
                            markAsRead: false,
                          ),
                        )
                        .then((value) => value.toList()),
                    overlayState: overlayState,
                  );
                  if (!uiContext.mounted || notifications == null) return;
                  final prepared = prepareNotificationsForDigest(notifications);
                  if (prepared.count == 0) {
                    await showDialog<void>(
                      context: uiContext,
                      builder: (context) => NotificationDigestDialog(
                        account: account,
                        digest: const ParsedNotificationDigest(
                          topics: [],
                          fallbackText: null,
                        ),
                      ),
                    );
                    return;
                  }
                  if (prepared.includesHomeContent ||
                      prepared.includesFollowersOnlyContent) {
                    final confirmed = await confirmLlmUse(
                      context: uiContext,
                      visibility: prepared.includesHomeContent
                          ? NoteVisibility.home
                          : NoteVisibility.followers,
                    );
                    if (!uiContext.mounted || !confirmed) return;
                  }
                  final digest = await futureWithCancelableDialog(
                    uiContext,
                    (cancelToken) => llmService
                        .generate(
                          text: prepared.promptInput,
                          prompt: buildNotificationDigestPrompt(),
                          purpose: 'notification-digest',
                          cancelToken: cancelToken,
                        )
                        .then((response) {
                          final parsed = parseNotificationDigestResponse(
                            response,
                            prepared.refs,
                          );
                          if (parsed == null) {
                            throw const TempuraLlmException(
                              'invalid notification digest response',
                            );
                          }
                          return parsed;
                        }),
                    overlayState: overlayState,
                  );
                  if (!uiContext.mounted || digest == null) return;
                  await showDialog<void>(
                    context: uiContext,
                    builder: (context) => NotificationDigestDialog(
                      account: account,
                      digest: digest,
                    ),
                  );
                },
                icon: const Icon(Icons.smart_toy),
              ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: t.misskey.all),
              Tab(text: t.misskey.mentions),
              Tab(text: t.misskey.directNotes),
              if (isLocked) Tab(text: t.misskey.followRequests),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            NotificationsListView(account: account),
            TimelineListView(tabSettings: TabSettings.mention(account)),
            TimelineListView(tabSettings: TabSettings.direct(account)),
            if (isLocked) FollowRequestsListView(account: account),
          ],
        ),
      ),
    );
  }
}
