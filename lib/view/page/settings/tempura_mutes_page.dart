import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/tempura_mutes_notifier_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../widget/acct_widget.dart';
import '../../widget/paginated_list_view.dart';
import '../../widget/time_widget.dart';
import '../../widget/user_avatar.dart';
import '../../widget/username_widget.dart';

class const TempuraMutesPage({super.key, required final Account account})
    extends ConsumerWidget {
  Widget _tile({
    required Account account,
    required UserDetailedNotMe user,
    required DateTime createdAt,
    required DateTime? expiresAt,
    required void Function() onDelete,
  }) {
    return ListTile(
      leading: UserAvatar(account: account, user: user, size: 32.0),
      title: UsernameWidget(account: account, user: user),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AcctWidget(account: account, user: user),
          TimeWidget(time: createdAt),
          TimeWidget(time: expiresAt, fallbackText: t.misskey.indefinitely),
        ],
      ),
      trailing: IconButton(
        tooltip: t.misskey.unmute,
        onPressed: onDelete,
        icon: const Icon(Icons.close),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quoteMutes = ref.watch(quoteMutesNotifierProvider(account));
    final decorationMutings = ref.watch(
      avatarDecorationMutingsNotifierProvider(account),
    );

    Future<void> deleteQuoteMute(QuoteMute mute) async {
      final confirmed = await confirm(
        context,
        message: t.misskey.deleteConfirm,
      );
      if (!context.mounted || !confirmed) return;
      await futureWithDialog(
        context,
        ref
            .read(quoteMutesNotifierProvider(account).notifier)
            .delete(mute.muteeId),
      );
    }

    Future<void> deleteDecorationMute(AvatarDecorationMuting mute) async {
      final confirmed = await confirm(
        context,
        message: t.misskey.deleteConfirm,
      );
      if (!context.mounted || !confirmed) return;
      await futureWithDialog(
        context,
        ref
            .read(avatarDecorationMutingsNotifierProvider(account).notifier)
            .delete(mute.muteeId),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.tempuraMutes)),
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
                    Tab(text: t.aria.quoteMutes),
                    Tab(text: t.aria.avatarDecorationMutes),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  PaginatedListView(
                    paginationState: quoteMutes,
                    itemBuilder: (context, mute) => _tile(
                      account: account,
                      user: mute.mutee,
                      createdAt: mute.createdAt,
                      expiresAt: mute.expiresAt,
                      onDelete: () => deleteQuoteMute(mute),
                    ),
                    onRefresh: () =>
                        ref.refresh(quoteMutesNotifierProvider(account).future),
                    loadMore: (skipError) => ref
                        .read(quoteMutesNotifierProvider(account).notifier)
                        .loadMore(skipError: skipError),
                    noItemsLabel: t.misskey.noUsers,
                  ),
                  PaginatedListView(
                    paginationState: decorationMutings,
                    itemBuilder: (context, mute) => _tile(
                      account: account,
                      user: mute.mutee,
                      createdAt: mute.createdAt,
                      expiresAt: mute.expiresAt,
                      onDelete: () => deleteDecorationMute(mute),
                    ),
                    onRefresh: () => ref.refresh(
                      avatarDecorationMutingsNotifierProvider(account).future,
                    ),
                    loadMore: (skipError) => ref
                        .read(
                          avatarDecorationMutingsNotifierProvider(account)
                              .notifier,
                        )
                        .loadMore(skipError: skipError),
                    noItemsLabel: t.misskey.noUsers,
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
