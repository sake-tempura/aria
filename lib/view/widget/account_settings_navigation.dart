import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/accounts_notifier_provider.dart';
import '../../provider/push_subscription_notifier_provider.dart';
import '../../provider/timeline_tabs_notifier_provider.dart';
import '../../util/future_with_dialog.dart';
import '../dialog/confirmation_dialog.dart';

enum AccountSettingsDestination {
  profile,
  privacy,
  security,
  invite,
  communityRoles,
  emojiPicker,
  drive,
  notifications,
  tempura,
  llm,
  recommendedPreferences,
  muteBlock,
  signOut,
}

class const AccountSettingsNavigation({
  super.key,
  required final Account account,
  final bool rail = false,
  final bool round = false,
  final AccountSettingsDestination? selectedDestination,
  final ScrollPhysics? physics,
}) extends ConsumerWidget {
  Widget _buildIcon(AccountSettingsDestination destination) {
    return switch (destination) {
      AccountSettingsDestination.profile => const Icon(Icons.person),
      AccountSettingsDestination.privacy => const Icon(Icons.lock),
      AccountSettingsDestination.security => const Icon(Icons.shield),
      AccountSettingsDestination.invite => const Icon(
        Icons.confirmation_number,
      ),
      AccountSettingsDestination.communityRoles => const Icon(Icons.badge),
      AccountSettingsDestination.emojiPicker => const Icon(Icons.emoji_symbols),
      AccountSettingsDestination.drive => const Icon(Icons.cloud),
      AccountSettingsDestination.notifications => const Icon(
        Icons.notifications,
      ),
      AccountSettingsDestination.tempura => const Icon(Icons.extension),
      AccountSettingsDestination.llm => const Icon(Icons.smart_toy),
      AccountSettingsDestination.recommendedPreferences => const Icon(
        Icons.adjust,
      ),
      AccountSettingsDestination.muteBlock => const Icon(Icons.block),
      AccountSettingsDestination.signOut => const Icon(Icons.logout),
    };
  }

  String _buildLabel(AccountSettingsDestination destination) {
    return switch (destination) {
      AccountSettingsDestination.profile => t.misskey.profile,
      AccountSettingsDestination.privacy => t.misskey.privacy,
      AccountSettingsDestination.security => t.misskey.security,
      AccountSettingsDestination.invite => t.misskey.invite,
      AccountSettingsDestination.communityRoles => t.aria.communityRoles,
      AccountSettingsDestination.emojiPicker => t.misskey.emojiPicker,
      AccountSettingsDestination.drive => t.misskey.drive,
      AccountSettingsDestination.notifications => t.misskey.notifications,
      AccountSettingsDestination.tempura => t.aria.tempuraSettings,
      AccountSettingsDestination.llm => t.aria.llmSettings,
      AccountSettingsDestination.recommendedPreferences =>
        t.aria.serverRecommendedPreferences,
      AccountSettingsDestination.muteBlock => t.misskey.muteAndBlock,
      AccountSettingsDestination.signOut => t.misskey.logout,
    };
  }

  Future<void> _onTap(
    WidgetRef ref,
    AccountSettingsDestination destination,
  ) async {
    if (destination == AccountSettingsDestination.signOut) {
      final confirmed = await confirm(
        ref.context,
        message: t.misskey.logoutConfirm,
      );
      if (!confirmed) return;
      if (!ref.context.mounted) return;
      await futureWithDialog(
        ref.context,
        ref
            .read(pushSubscriptionNotifierProvider(account).notifier)
            .unsubscribe()
            .then((_) => true),
      );
      await ref.read(accountsNotifierProvider.notifier).remove(account);
      if (!ref.context.mounted) return;
      final tabs = ref
          .read(timelineTabsNotifierProvider)
          .where((tab) => tab.account == account);
      if (tabs.isNotEmpty) {
        final confirmed = await confirm(
          ref.context,
          message: t.aria.deleteAccountTabsConfirm(n: tabs.length),
        );
        if (confirmed) {
          await ref
              .read(timelineTabsNotifierProvider.notifier)
              .deleteAll(tabs.map((tab) => tab.id).nonNulls);
        }
      }
      if (!ref.context.mounted) return;
      ref.context.pop();
      if (selectedDestination != null && ref.context.canPop()) {
        ref.context.pop();
      }
    } else {
      final location = switch (destination) {
        AccountSettingsDestination.profile =>
          '/settings/accounts/$account/profile',
        AccountSettingsDestination.privacy =>
          '/settings/accounts/$account/privacy',
        AccountSettingsDestination.security =>
          '/settings/accounts/$account/security',
        AccountSettingsDestination.invite =>
          '/settings/accounts/$account/invite',
        AccountSettingsDestination.communityRoles =>
          '/settings/accounts/$account/community-roles',
        AccountSettingsDestination.emojiPicker =>
          '/settings/accounts/$account/emoji-picker',
        AccountSettingsDestination.drive => '/settings/accounts/$account/drive',
        AccountSettingsDestination.notifications =>
          '/settings/accounts/$account/notifications',
        AccountSettingsDestination.tempura =>
          '/settings/accounts/$account/tempura',
        AccountSettingsDestination.llm => '/settings/accounts/$account/llm',
        AccountSettingsDestination.recommendedPreferences =>
          '/settings/accounts/$account/recommended-preferences',
        AccountSettingsDestination.muteBlock =>
          '/settings/accounts/$account/mute-block',
        AccountSettingsDestination.signOut => throw UnsupportedError(
          'unreachable',
        ),
      };
      if (selectedDestination != null) {
        ref.context.replace(location);
      } else {
        await ref.context.push(location);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      shrinkWrap: true,
      physics: physics,
      padding: EdgeInsets.zero,
      children: AccountSettingsDestination.values
          .mapIndexed(
            (index, destination) => rail
                ? IconButtonTheme(
                    data: IconButtonThemeData(
                      style: IconButton.styleFrom(
                        foregroundColor:
                            destination == AccountSettingsDestination.signOut
                            ? Theme.of(context).colorScheme.error
                            : null,
                        disabledForegroundColor: Theme.of(context)
                            .colorScheme
                            .primary,
                        minimumSize: const Size(48.0, 48.0),
                      ),
                    ),
                    child: IconButton(
                      tooltip: _buildLabel(destination),
                      onPressed: destination != selectedDestination
                          ? () => _onTap(ref, destination)
                          : null,
                      icon: _buildIcon(destination),
                    ),
                  )
                : ListTile(
                    leading: _buildIcon(destination),
                    title: Text(_buildLabel(destination)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: round && index == 0
                            ? const Radius.circular(8.0)
                            : Radius.zero,
                        bottom:
                            round &&
                                index ==
                                    AccountSettingsDestination.values.length - 1
                            ? const Radius.circular(8.0)
                            : Radius.zero,
                      ),
                    ),
                    onTap: destination != selectedDestination
                        ? () => _onTap(ref, destination)
                        : null,
                    selected: destination == selectedDestination,
                    iconColor: destination == AccountSettingsDestination.signOut
                        ? Theme.of(context).colorScheme.error
                        : null,
                    textColor: destination == AccountSettingsDestination.signOut
                        ? Theme.of(context).colorScheme.error
                        : null,
                  ),
          )
          .toList(),
    );
  }
}
