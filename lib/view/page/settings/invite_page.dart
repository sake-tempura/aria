import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../constant/shortcuts.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/endpoints_notifier_provider.dart';
import '../../../provider/api/i_notifier_provider.dart';
import '../../../provider/api/invite_codes_notifier_provider.dart';
import '../../../provider/api/meta_notifier_provider.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../provider/server_url_notifier_provider.dart';
import '../../../util/copy_text.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/role_permissions.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../dialog/message_dialog.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/paginated_list_view.dart';
import '../../widget/time_widget.dart';
import '../../widget/user_preview.dart';

class const InvitePage({super.key, required final Account account})
    extends HookConsumerWidget {
  Widget _inviteTile(
    BuildContext context,
    WidgetRef ref,
    Account account,
    InviteCode invite,
  ) {
    final expired = invite.expiresAt?.isBefore(DateTime.now().toUtc()) ?? false;
    final status = invite.used
        ? t.misskey.used
        : expired
        ? t.misskey.expired
        : t.misskey.unused;
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));
    final inviteUrl = serverUrl.replace(
      queryParameters: {
        ...serverUrl.queryParameters,
        'invite-code': invite.code,
      },
    );

    return ExpansionTile(
      leading: Icon(
        invite.used
            ? Icons.check_circle_outline
            : expired
            ? Icons.error_outline
            : Icons.confirmation_number_outlined,
        color: invite.used || expired
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
      ),
      title: Text(invite.code, style: const TextStyle(fontFamily: 'monospace')),
      subtitle: Text(status),
      childrenPadding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
      children: [
        if (invite.description case final description?
            when description.isNotEmpty)
          ListTile(
            dense: true,
            title: Text(t.misskey.description),
            subtitle: Text(description),
          ),
        if (!invite.used)
          if (invite.expiresAt case final expiresAt?)
            ListTile(
              dense: true,
              title: Text(t.misskey.expirationDate),
              subtitle: TimeWidget(time: expiresAt),
            ),
        if (invite.usedAt case final usedAt?)
          ListTile(
            dense: true,
            title: Text(t.misskey.inviteCodeUsedAt),
            subtitle: TimeWidget(time: usedAt),
          ),
        if (invite.usedBy case final usedBy?)
          ListTile(
            dense: true,
            title: Text(t.misskey.registeredUserUsingInviteCode),
            subtitle: UserPreview(account: account, user: usedBy),
          ),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: [
            if (!invite.used && !expired) ...[
              FilledButton.tonalIcon(
                onPressed: () => copyToClipboard(context, inviteUrl.toString()),
                icon: const Icon(Icons.link),
                label: Text(t.aria.copyInviteUrl),
              ),
              FilledButton.tonalIcon(
                onPressed: () => copyToClipboard(context, invite.code),
                icon: const Icon(Icons.copy),
                label: Text(t.aria.copyInviteCode),
              ),
            ],
            if (!invite.used)
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () async {
                  final confirmed = await confirm(
                    context,
                    message: t.misskey.deleteConfirm,
                  );
                  if (!context.mounted || !confirmed) return;
                  final result = await futureWithDialog(
                    context,
                    ref
                        .read(misskeyProvider(account))
                        .inviteDelete(InviteDeleteRequest(inviteId: invite.id))
                        .then((_) => true),
                  );
                  if (result != true) return;
                  ref.invalidate(inviteCodesNotifierProvider(account));
                  ref.invalidate(inviteLimitProvider(account));
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(t.misskey.delete),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(iNotifierProvider(account)).value;
    final meta = ref.watch(metaNotifierProvider(account.host)).value;
    final skipEmailAuth = useState(false);
    final skipApproval = useState(false);
    final descriptionController = useTextEditingController();
    final canInvite = canUseAdministratorBypassedRolePolicy(
      i,
      i?.policies?.canInvite,
    );
    final supported =
        ref
            .watch(endpointsNotifierProvider(account.host))
            .value
            ?.contains('invite/list') ??
        false;
    final showInvite =
        supported &&
        ((meta?.disableRegistration ?? false) ||
            (meta?.approvalRequiredForSignup ?? false) ||
            (meta?.emailRequiredForSignup ?? false) ||
            (meta?.enableSignupRateLimit ?? false));
    final limit = showInvite
        ? ref.watch(inviteLimitProvider(account))
        : const AsyncData<int?>(null);
    final inviteLimitCycle = i?.policies?.inviteLimitCycle;
    final inviteLimitResetCycle =
        inviteLimitCycle != null && inviteLimitCycle > 0
        ? switch (inviteLimitCycle) {
            < 60 => '$inviteLimitCycle${t.misskey.time_.minute}',
            _ when inviteLimitCycle < 60 * 24 =>
              '${inviteLimitCycle ~/ 60}${t.misskey.time_.hour}',
            _ => '${inviteLimitCycle ~/ (60 * 24)}${t.misskey.time_.day}',
          }
        : null;

    Future<void> create() async {
      final invite = await futureWithDialog(
        context,
        ref
            .read(misskeyProvider(account))
            .inviteCreate(
              InviteCreateRequest(
                skipEmailAuth: skipEmailAuth.value,
                skipApproval: skipApproval.value,
                description: descriptionController.text.trim().isEmpty
                    ? null
                    : descriptionController.text.trim(),
              ),
            ),
      );
      if (!context.mounted || invite == null) return;
      descriptionController.clear();
      ref.invalidate(inviteCodesNotifierProvider(account));
      ref.invalidate(inviteLimitProvider(account));
      await showMessageDialog(
        context,
        '${t.misskey.invitationCode}: ${invite.code}',
        icon: const Icon(Icons.check_circle_outline),
      );
    }

    return AccountSettingsScaffold(
      account: account,
      selectedDestination: AccountSettingsDestination.invite,
      appBar: AppBar(title: Text(t.misskey.invite)),
      body: !canInvite || !showInvite
          ? Center(child: Text(t.misskey.nothing))
          : PaginatedListView(
              paginationState: ref.watch(inviteCodesNotifierProvider(account)),
              header: SliverToBoxAdapter(
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.all(8.0),
                    width: maxContentWidth,
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((i?.policies?.inviteLimit ?? 0) > 0 &&
                                inviteLimitResetCycle != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text(
                                  t.misskey.inviteLimitResetCycle(
                                    limit: i?.policies?.inviteLimit ?? 0,
                                    time: inviteLimitResetCycle,
                                  ),
                                ),
                              ),
                            if ((i?.policies?.canSkipInviteEmailAuth ??
                                    false) ||
                                (i?.policies?.canSkipInviteApproval ??
                                    false)) ...[
                              if (i?.policies?.canSkipInviteEmailAuth ?? false)
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(t.aria.skipInviteEmailAuth),
                                  value: skipEmailAuth.value,
                                  onChanged: (value) =>
                                      skipEmailAuth.value = value,
                                ),
                              if (i?.policies?.canSkipInviteApproval ?? false)
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(t.aria.skipInviteApproval),
                                  value: skipApproval.value,
                                  onChanged: (value) =>
                                      skipApproval.value = value,
                                ),
                            ],
                            Shortcuts(
                              shortcuts: disablingTextShortcuts,
                              child: TextField(
                                controller: descriptionController,
                                maxLength: 256,
                                decoration: InputDecoration(
                                  labelText: t.misskey.description,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            Row(
                              children: [
                                Expanded(
                                  child: switch (limit) {
                                    AsyncData(value: final remaining?) => Text(
                                      t.misskey.createLimitRemaining(
                                        limit: remaining,
                                      ),
                                    ),
                                    _ => const SizedBox.shrink(),
                                  },
                                ),
                                FilledButton.icon(
                                  onPressed: switch (limit) {
                                    AsyncData(value: final remaining?)
                                        when remaining <= 0 =>
                                      null,
                                    _ => create,
                                  },
                                  icon: const Icon(Icons.person_add),
                                  label: Text(t.misskey.createInviteCode),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              itemBuilder: (context, invite) =>
                  _inviteTile(context, ref, account, invite),
              onRefresh: () async {
                ref.invalidate(inviteLimitProvider(account));
                final _ = await ref.refresh(
                  inviteCodesNotifierProvider(account).future,
                );
              },
              loadMore: (skipError) => ref
                  .read(inviteCodesNotifierProvider(account).notifier)
                  .loadMore(skipError: skipError),
              noItemsLabel: t.misskey.nothing,
            ),
    );
  }
}
