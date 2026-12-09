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
    final canUseLlm =
        llmSettings.mode == TempuraLlmMode.direct ||
        (capabilities?.serverLlm ?? false);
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
                  final notifications = await futureWithDialog(
                    context,
                    ref
                        .read(misskeyProvider(account))
                        .i
                        .notifications(
                          const INotificationsRequest(
                            limit: notificationDigestLimit,
                            markAsRead: false,
                          ),
                        )
                        .then((value) => value.toList()),
                  );
                  if (!context.mounted || notifications == null) return;
                  final prepared = prepareNotificationsForDigest(notifications);
                  if (prepared.count == 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t.misskey.noNotifications)),
                    );
                    return;
                  }
                  if (prepared.includesHomeContent ||
                      prepared.includesFollowersOnlyContent) {
                    final confirmed = await confirmLlmUse(
                      context: context,
                      visibility: prepared.includesHomeContent
                          ? NoteVisibility.home
                          : NoteVisibility.followers,
                    );
                    if (!context.mounted || !confirmed) return;
                  }
                  final result = await futureWithDialog(
                    context,
                    ref
                        .read(tempuraLlmServiceProvider(account))
                        .generate(
                          text: prepared.promptInput,
                          prompt: 'Summarize these Misskey notifications into a concise digest. Group similar events into at most 5 topics, preserve important mentions/replies, and use the same language as the notification content. Do not invent facts, usernames, or URLs, and do not include URLs in the output.',
                          purpose: 'notification-digest',
                        ),
                  );
                  if (!context.mounted || result == null) return;
                  await showLlmTextResult(
                    context: context,
                    title: t.aria.llmNotificationDigest,
                    result: result,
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
