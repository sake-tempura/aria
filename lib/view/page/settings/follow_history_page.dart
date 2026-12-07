import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/follow_history_notifier_provider.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../dialog/radio_dialog.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/paginated_list_view.dart';
import '../../widget/time_widget.dart';
import '../../widget/user_avatar.dart';
import '../../widget/username_widget.dart';

class const FollowHistoryPage({super.key, required final Account account})
    extends HookConsumerWidget {
  String _followTypeLabel(FollowHistoryType? type) {
    return switch (type) {
      FollowHistoryType.follow => t.aria.followHistoryFollow,
      FollowHistoryType.unFollow => t.aria.followHistoryUnfollow,
      FollowHistoryType.wasFollow => t.aria.followHistoryWasFollow,
      FollowHistoryType.wasUnFollow => t.aria.followHistoryWasUnfollow,
      FollowHistoryType.blocked => t.aria.followHistoryBlocked,
      FollowHistoryType.unBlocked => t.aria.followHistoryUnblocked,
      FollowHistoryType.wasBlocked => t.aria.followHistoryWasBlocked,
      FollowHistoryType.wasUnBlocked => t.aria.followHistoryWasUnblocked,
      null => t.misskey.unknown,
    };
  }

  String _requestTypeLabel(FollowRequestHistoryType? type) {
    return switch (type) {
      FollowRequestHistoryType.sent => t.aria.followRequestHistorySent,
      FollowRequestHistoryType.received => t.aria.followRequestHistoryReceived,
      FollowRequestHistoryType.approved => t.aria.followRequestHistoryApproved,
      FollowRequestHistoryType.rejected => t.aria.followRequestHistoryRejected,
      FollowRequestHistoryType.wasApproved =>
        t.aria.followRequestHistoryWasApproved,
      FollowRequestHistoryType.wasRejected =>
        t.aria.followRequestHistoryWasRejected,
      FollowRequestHistoryType.wasBlocked => t.aria.followHistoryWasBlocked,
      FollowRequestHistoryType.wasUnBlocked => t.aria.followHistoryWasUnblocked,
      null => t.misskey.unknown,
    };
  }

  UserLite _followCounterpart(FollowingHistoryResponse item) {
    return switch (item.type) {
      FollowHistoryType.wasFollow ||
      FollowHistoryType.wasUnFollow ||
      FollowHistoryType.wasBlocked ||
      FollowHistoryType.wasUnBlocked => item.fromUser,
      _ => item.toUser,
    };
  }

  UserLite _requestCounterpart(FollowingRequestsHistoryResponse item) {
    return switch (item.type) {
      FollowRequestHistoryType.received ||
      FollowRequestHistoryType.approved ||
      FollowRequestHistoryType.rejected => item.fromUser,
      _ => item.toUser,
    };
  }

  Widget _userTile(
    Account account, {
    required UserLite user,
    required String action,
    required DateTime timestamp,
  }) {
    return ListTile(
      leading: UserAvatar(account: account, user: user),
      title: UsernameWidget(account: account, user: user),
      subtitle: Text(action),
      trailing: TimeWidget(time: timestamp),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = useState<FollowHistoryType?>(null);
    final requestType = useState<FollowRequestHistoryType?>(null);
    final history = ref.watch(
      followHistoryNotifierProvider(account, type: type.value),
    );
    final requestHistory = ref.watch(
      followRequestHistoryNotifierProvider(account, type: requestType.value),
    );

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(
        title: Text(t.aria.followHistory),
        actions: [
          PopupMenuButton<void>(
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: () async {
                  final result = await showRadioDialog(
                    context,
                    title: Text(t.aria.followHistory),
                    values: [null, ...FollowHistoryType.values],
                    initialValue: type.value,
                    titleBuilder: (context, value) => Text(
                      value == null
                          ? t.aria.filterAll
                          : _followTypeLabel(value),
                    ),
                  );
                  type.value = result;
                },
                child: Text(t.aria.filterFollowHistory),
              ),
              PopupMenuItem(
                onTap: () async {
                  final result = await showRadioDialog(
                    context,
                    title: Text(t.aria.followRequestHistory),
                    values: [null, ...FollowRequestHistoryType.values],
                    initialValue: requestType.value,
                    titleBuilder: (context, value) => Text(
                      value == null
                          ? t.aria.filterAll
                          : _requestTypeLabel(value),
                    ),
                  );
                  requestType.value = result;
                },
                child: Text(t.aria.filterFollowRequestHistory),
              ),
              PopupMenuItem(
                onTap: () async {
                  final confirmed = await confirm(
                    context,
                    message: t.aria.clearFollowHistoryConfirm,
                  );
                  if (!context.mounted || !confirmed) return;
                  await futureWithDialog(
                    context,
                    Future.wait([
                      ref
                          .read(misskeyProvider(account))
                          .following
                          .history(const FollowingHistoryRequest(delete: true)),
                      ref
                          .read(misskeyProvider(account))
                          .following
                          .requests
                          .history(
                            const FollowingRequestsHistoryRequest(delete: true),
                          ),
                    ]).then((_) => ()),
                  );
                  ref.invalidate(followHistoryNotifierProvider(account));
                  ref.invalidate(followRequestHistoryNotifierProvider(account));
                },
                child: Text(
                  t.aria.clearFollowHistory,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
      body: DefaultTabController(
        length: 2,
        child: Column(
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.all(8.0),
                width: maxContentWidth,
                child: TabBar(
                  tabs: [
                    Tab(text: t.aria.followHistory),
                    Tab(text: t.aria.followRequestHistory),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  PaginatedListView(
                    paginationState: history,
                    itemBuilder: (context, item) => _userTile(
                      account,
                      user: _followCounterpart(item),
                      action: _followTypeLabel(item.type),
                      timestamp: item.timestamp,
                    ),
                    onRefresh: () => ref.refresh(
                      followHistoryNotifierProvider(
                        account,
                        type: type.value,
                      ).future,
                    ),
                    loadMore: (skipError) => ref
                        .read(
                          followHistoryNotifierProvider(
                            account,
                            type: type.value,
                          ).notifier,
                        )
                        .loadMore(skipError: skipError),
                  ),
                  PaginatedListView(
                    paginationState: requestHistory,
                    itemBuilder: (context, item) => _userTile(
                      account,
                      user: _requestCounterpart(item),
                      action: _requestTypeLabel(item.type),
                      timestamp: item.timestamp,
                    ),
                    onRefresh: () => ref.refresh(
                      followRequestHistoryNotifierProvider(
                        account,
                        type: requestType.value,
                      ).future,
                    ),
                    loadMore: (skipError) => ref
                        .read(
                          followRequestHistoryNotifierProvider(
                            account,
                            type: requestType.value,
                          ).notifier,
                        )
                        .loadMore(skipError: skipError),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
