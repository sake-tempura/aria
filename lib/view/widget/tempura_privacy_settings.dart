import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/endpoint_parameters_provider.dart';
import '../../provider/api/endpoints_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../provider/token_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/native_user_token.dart';
import '../../util/role_permissions.dart';
import '../../util/show_toast.dart';
import '../../util/truncate_account.dart';
import '../dialog/authentication_dialog.dart';
import '../dialog/captcha_dialog.dart';
import '../dialog/confirmation_dialog.dart';
import '../dialog/profile_counts_dialog.dart';
import '../dialog/radio_dialog.dart';
import '../dialog/text_field_dialog.dart';

class const TempuraPrivacySettings({super.key, required final Account account})
    extends ConsumerWidget {
  bool _hasParameter(WidgetRef ref, String name) {
    return ref.watch(
      endpointParametersProvider(account, 'i/update').select(
        (params) => params.value?.any((param) => param.name == name) ?? false,
      ),
    );
  }

  String _receiveLabel(ReceiveSpecifiedNotesFrom? value) {
    return switch (value ?? ReceiveSpecifiedNotesFrom.all) {
      ReceiveSpecifiedNotesFrom.all => t.misskey.all,
      ReceiveSpecifiedNotesFrom.following => t.misskey.following,
      ReceiveSpecifiedNotesFrom.nobody => t.aria.nobody,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    if (i == null) return const SizedBox.shrink();
    final hasProfileCountsControl =
        ref
            .watch(endpointsNotifierProvider(account.host))
            .value
            ?.contains('i/profile-counts-control') ??
        false;
    final canUpdateCounters =
        (i.policies?.canUpdateCounters ?? false) &&
        isNativeUserToken(ref.watch(tokenProvider(account)));
    final hasTruncateAccount =
        ref
            .watch(endpointsNotifierProvider(account.host))
            .value
            ?.contains('i/truncate-account') ??
        false;
    final canUseTruncate = canUseAdministratorBypassedRolePolicy(
      i,
      i.policies?.canUseTruncate,
    );
    Future<void> update(Future<void> future) =>
        futureWithDialog(context, future);

    return Column(
      children: [
        if (ref
                .watch(endpointsNotifierProvider(account.host))
                .value
                ?.contains('notes/make-private-many') ??
            false)
          ListTile(
            leading: const Icon(Icons.lock_reset),
            title: Text(t.aria.makePrivateMany),
            trailing: const Icon(Icons.navigate_next),
            onTap: () => context.push(
              '/settings/accounts/$account/privacy/make-private-many',
            ),
          ),
        if (hasTruncateAccount && canUseTruncate)
          Builder(
            builder: (context) {
              final errorColor = Theme.of(context).colorScheme.error;
              return ListTile(
                leading: Icon(Icons.recycling, color: errorColor),
                title: Text(
                  t.aria.accountTruncate,
                  style: TextStyle(color: errorColor),
                ),
                subtitle: Text(
                  i.isDeleted
                      ? t.aria.accountTruncateInProgress
                      : t.aria.accountTruncateDescription,
                ),
                trailing: const Icon(Icons.navigate_next),
                enabled: !i.isDeleted,
                onTap: i.isDeleted
                    ? null
                    : () async {
                        final confirmed = await confirm(
                          context,
                          icon: const Icon(Icons.warning_amber),
                          title: Text(t.aria.accountTruncate),
                          message: t.aria.accountTruncateConfirm,
                        );
                        if (!context.mounted || !confirmed) return;
                        final result = await showDialog<AuthenticationResult>(
                          context: context,
                          builder: (context) => AuthenticationDialog(
                            twoFactorEnabled: i.twoFactorEnabled ?? false,
                          ),
                        );
                        if (!context.mounted || result == null) return;
                        // Captcha/email dialogs open while this future is in
                        // progress, so do not cover them with the manual overlay.
                        final started = await futureWithDialog(
                          context,
                          truncateAccountWithSecureAuthentication(
                            ref,
                            account,
                            password: result.password,
                            token: result.token,
                            twoFactorEnabled: i.twoFactorEnabled ?? false,
                            requestEmailCode: () async {
                              if (!context.mounted) return null;
                              return await showTextFieldDialog(
                                context,
                                title: Text(t.aria.emailLoginCode),
                                decoration: InputDecoration(
                                  labelText: t.aria.emailLoginCode,
                                  helperText: t.aria.emailLoginCodeDescription,
                                ),
                                maxLength: 6,
                              );
                            },
                            requestCaptcha: (provider, meta) async {
                              if (!context.mounted) return null;
                              return await showDialog<String>(
                                context: context,
                                builder: (context) => CaptchaDialog(
                                  meta: meta,
                                  provider: provider,
                                  serverUrl: ref.read(
                                    serverUrlNotifierProvider(account.host),
                                  ),
                                ),
                              );
                            },
                          ),
                          overlay: false,
                        );
                        if ((started ?? false) && context.mounted) {
                          showToast(
                            context: context,
                            message: t.aria.accountTruncateStarted,
                          );
                        }
                        if (context.mounted) {
                          ref.invalidate(iNotifierProvider(account));
                        }
                      },
              );
            },
          ),
        if ((ref
                    .watch(endpointsNotifierProvider(account.host))
                    .value
                    ?.contains('following/history') ??
                false) ||
            (ref
                    .watch(endpointsNotifierProvider(account.host))
                    .value
                    ?.contains('following/requests/history') ??
                false))
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(t.aria.followHistory),
            trailing: const Icon(Icons.navigate_next),
            onTap: () => context.push(
              '/settings/accounts/$account/privacy/follow-history',
            ),
          ),
        if (_hasParameter(ref, 'carefulBot'))
          SwitchListTile(
            title: Text(t.aria.carefulBot),
            subtitle: Text(t.aria.carefulBotDescription),
            value: i.carefulBot,
            onChanged: (value) => update(
              ref
                  .read(iNotifierProvider(account).notifier)
                  .setCarefulBot(value),
            ),
          ),
        if (_hasParameter(ref, 'autoRejectFollowRequest'))
          SwitchListTile(
            title: Text(t.aria.autoRejectFollowRequest),
            value: i.autoRejectFollowRequest ?? false,
            onChanged: (value) => update(
              ref
                  .read(iNotifierProvider(account).notifier)
                  .setAutoRejectFollowRequest(value),
            ),
          ),
        if (_hasParameter(ref, 'autoFollowBack'))
          SwitchListTile(
            title: Text(t.aria.autoFollowBack),
            value: i.autoFollowBack ?? false,
            onChanged: (value) => update(
              ref
                  .read(iNotifierProvider(account).notifier)
                  .setAutoFollowBack(value),
            ),
          ),
        if (_hasParameter(ref, 'autoFollowOnMove'))
          SwitchListTile(
            title: Text(t.aria.autoFollowOnMove),
            subtitle: Text(t.aria.autoFollowOnMoveDescription),
            value: i.autoFollowOnMove ?? false,
            onChanged: (value) => update(
              ref
                  .read(iNotifierProvider(account).notifier)
                  .setAutoFollowOnMove(value),
            ),
          ),
        if (_hasParameter(ref, 'receiveSpecifiedNotesFrom'))
          ListTile(
            title: Text(t.aria.receiveSpecifiedNotesFrom),
            subtitle: Text(_receiveLabel(i.receiveSpecifiedNotesFrom)),
            trailing: const Icon(Icons.navigate_next),
            onTap: () async {
              final result = await showRadioDialog(
                context,
                title: Text(t.aria.receiveSpecifiedNotesFrom),
                values: ReceiveSpecifiedNotesFrom.values,
                initialValue:
                    i.receiveSpecifiedNotesFrom ??
                    ReceiveSpecifiedNotesFrom.all,
                titleBuilder: (context, value) => Text(_receiveLabel(value)),
              );
              if (!context.mounted || result == null) return;
              await update(
                ref
                    .read(iNotifierProvider(account).notifier)
                    .setReceiveSpecifiedNotesFrom(result),
              );
            },
          ),
        if (_hasParameter(ref, 'outboxFilter'))
          ListTile(
            title: Text(t.aria.outboxFilter),
            subtitle: Text(t.aria.outboxFilterDescription),
            trailing: const Icon(Icons.navigate_next),
            onTap: () async {
              var value = i.outboxFilter ?? const UserOutboxFilter();
              final result = await showDialog<UserOutboxFilter>(
                context: context,
                builder: (context) => StatefulBuilder(
                  builder: (context, setState) => AlertDialog(
                    title: Text(t.aria.outboxFilter),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CheckboxListTile(
                          value: value.public,
                          title: Text(t.misskey.visibility_.public),
                          onChanged: (checked) => setState(
                            () => value = value.copyWith(
                              public: checked ?? false,
                            ),
                          ),
                        ),
                        CheckboxListTile(
                          value: value.publicNonLtl,
                          title: Text(t.aria.publicNonLtl),
                          onChanged: (checked) => setState(
                            () => value = value.copyWith(
                              publicNonLtl: checked ?? false,
                            ),
                          ),
                        ),
                        CheckboxListTile(
                          value: value.home,
                          title: Text(t.misskey.visibility_.home),
                          onChanged: (checked) => setState(
                            () =>
                                value = value.copyWith(home: checked ?? false),
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => context.pop(),
                        child: Text(t.misskey.cancel),
                      ),
                      FilledButton(
                        onPressed: () => context.pop(value),
                        child: Text(t.misskey.save),
                      ),
                    ],
                  ),
                ),
              );
              if (result != null) {
                await update(
                  ref
                      .read(iNotifierProvider(account).notifier)
                      .setOutboxFilter(result),
                );
              }
            },
          ),
        if (_hasParameter(ref, 'webFeedFilter'))
          ListTile(
            title: Text(t.aria.webFeedFilter),
            trailing: const Icon(Icons.navigate_next),
            onTap: () async {
              var value = i.webFeedFilter ?? const UserWebFeedFilter();
              final result = await showDialog<UserWebFeedFilter>(
                context: context,
                builder: (context) => StatefulBuilder(
                  builder: (context, setState) => AlertDialog(
                    title: Text(t.aria.webFeedFilter),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CheckboxListTile(
                          value: value.disableRss,
                          title: const Text('RSS'),
                          onChanged: (checked) => setState(
                            () => value = value.copyWith(
                              disableRss: checked ?? false,
                            ),
                          ),
                        ),
                        CheckboxListTile(
                          value: value.disableAtom,
                          title: const Text('Atom'),
                          onChanged: (checked) => setState(
                            () => value = value.copyWith(
                              disableAtom: checked ?? false,
                            ),
                          ),
                        ),
                        CheckboxListTile(
                          value: value.disableJson,
                          title: const Text('JSON'),
                          onChanged: (checked) => setState(
                            () => value = value.copyWith(
                              disableJson: checked ?? false,
                            ),
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => context.pop(),
                        child: Text(t.misskey.cancel),
                      ),
                      FilledButton(
                        onPressed: () => context.pop(value),
                        child: Text(t.misskey.save),
                      ),
                    ],
                  ),
                ),
              );
              if (result != null) {
                await update(
                  ref
                      .read(iNotifierProvider(account).notifier)
                      .setWebFeedFilter(result),
                );
              }
            },
          ),
        if (hasProfileCountsControl)
          ListTile(
            leading: const Icon(Icons.pin),
            title: Text(t.aria.profileCountsControl),
            subtitle: Text(
              canUpdateCounters
                  ? t.aria.profileCountsControlDescription
                  : (i.policies?.canUpdateCounters ?? false)
                  ? t.aria.secureEndpointUnavailable
                  : t.aria.profileCountsControlUnavailable,
            ),
            trailing: const Icon(Icons.navigate_next),
            enabled: canUpdateCounters,
            onTap: canUpdateCounters
                ? () async {
                    final result =
                        await showDialog<IProfileCountsControlRequest>(
                          context: context,
                          builder: (context) => ProfileCountsDialog(
                            initialFollowersCount: i.followersCount,
                            initialFollowingCount: i.followingCount,
                            initialNotesCount: i.notesCount,
                          ),
                        );
                    if (!context.mounted || result == null) return;
                    final confirmed = await confirm(
                      context,
                      message: t.aria.profileCountsControlConfirm,
                    );
                    if (!context.mounted || !confirmed) return;
                    await update(
                      ref
                          .read(misskeyProvider(account))
                          .i
                          .profileCountsControl(result),
                    );
                    ref.invalidate(iNotifierProvider(account));
                  }
                : null,
          ),
        if (_hasParameter(ref, 'blockedInstances'))
          ListTile(
            title: Text(t.misskey.blockedInstances),
            subtitle: Text(
              i.blockedInstances.isEmpty
                  ? t.misskey.notSet
                  : i.blockedInstances.join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.navigate_next),
            onTap: () async {
              final result = await showTextFieldDialog(
                context,
                title: Text(t.misskey.blockedInstances),
                initialText: i.blockedInstances.join('\n'),
                minLines: 3,
                maxLines: null,
              );
              if (result != null) {
                await update(
                  ref
                      .read(iNotifierProvider(account).notifier)
                      .setBlockedInstances(
                        result
                            .split(RegExp(r'[\n,\s]+'))
                            .map((host) => host.trim())
                            .where((host) => host.isNotEmpty)
                            .toSet()
                            .toList(),
                      ),
                );
              }
            },
          ),
        for (final (parameter, title, value, setter) in [
          (
            'hideActivity',
            t.aria.hideActivity,
            i.hideActivity ?? false,
            (bool value) => ref
                .read(iNotifierProvider(account).notifier)
                .setHideActivity(value),
          ),
          (
            'hideNoteFromOverview',
            t.aria.hideNoteFromOverview,
            i.hideNoteFromOverview ?? false,
            (bool value) => ref
                .read(iNotifierProvider(account).notifier)
                .setHideNoteFromOverview(value),
          ),
          (
            'hidePublicNotes',
            t.aria.hidePublicNotes,
            i.hidePublicNotes ?? false,
            (bool value) => ref
                .read(iNotifierProvider(account).notifier)
                .setHidePublicNotes(value),
          ),
          (
            'hideHomeNotes',
            t.aria.hideHomeNotes,
            i.hideHomeNotes ?? false,
            (bool value) => ref
                .read(iNotifierProvider(account).notifier)
                .setHideHomeNotes(value),
          ),
          (
            'hideLocalOnlyNotes',
            t.aria.hideLocalOnlyNotes,
            i.hideLocalOnlyNotes ?? false,
            (bool value) => ref
                .read(iNotifierProvider(account).notifier)
                .setHideLocalOnlyNotes(value),
          ),
        ])
          if (_hasParameter(ref, parameter))
            SwitchListTile(
              title: Text(title),
              value: value,
              onChanged: (value) => update(setter(value)),
            ),
      ],
    );
  }
}
