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
                  final confirmed = await confirmLlmUse(
                    context: context,
                    visibility: NoteVisibility.home,
                  );
                  if (!context.mounted || !confirmed) return;
                  final notifications = await futureWithDialog(
                    context,
                    ref
                        .read(misskeyProvider(account))
                        .i
                        .notifications(const INotificationsRequest(limit: 30))
                        .then((value) => value.toList()),
                  );
                  if (!context.mounted || notifications == null) return;
                  final text = notifications
                      .map((notification) {
                        final user = notification.user;
                        final note = notification.note;
                        return [
                          'type: ${notification.type?.name ?? 'unknown'}',
                          if (user != null) 'user: ${user.username}',
                          if (note?.cw case final cw?) 'cw: $cw',
                          if (note?.text case final noteText?)
                            'text: $noteText',
                        ].join('\n');
                      })
                      .join('\n---\n');
                  if (text.isEmpty) return;
                  final result = await futureWithDialog(
                    context,
                    ref
                        .read(tempuraLlmServiceProvider(account))
                        .generate(
                          text: text,
                          prompt: 'Summarize these Misskey notifications into a concise digest. Group similar events, preserve important mentions/replies, and use the same language as the notification content. Do not expose private note contents beyond this conversation.',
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
