import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/community_roles_provider.dart';
import '../../../provider/api/endpoints_notifier_provider.dart';
import '../../../provider/api/i_notifier_provider.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../provider/api/roles_provider.dart';
import '../../../provider/token_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/native_user_token.dart';
import '../../dialog/community_role_edit_dialog.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/error_message.dart';
import '../../widget/image_widget.dart';

class const CommunityRolesPage({super.key, required final Account account})
    extends HookConsumerWidget {
  Future<void> _editRole(
    BuildContext context,
    WidgetRef ref,
    RolesListResponse role,
  ) async {
    await showDialog<bool>(
      context: context,
      builder: (context) =>
          CommunityRoleEditDialog(account: account, role: role),
    );
  }

  Future<void> _toggleAssigned(
    BuildContext context,
    WidgetRef ref,
    RolesListResponse role,
    bool assigned,
  ) async {
    if (assigned) {
      final confirmed = await confirm(
        context,
        message: '${t.aria.leaveCommunityRole}: ${role.name}',
      );
      if (!context.mounted || !confirmed) return;
    }
    final misskey = ref.read(misskeyProvider(account));
    final result = await futureWithDialog(
      context,
      (assigned
              ? misskey.roles.unassign(RolesUnassignRequest(roleId: role.id))
              : misskey.roles.assign(RolesAssignRequest(roleId: role.id)))
          .then((_) => true),
    );
    if (result == true) {
      ref.invalidate(communityRolesProvider(account));
      ref.invalidate(assignedCommunityRolesProvider(account));
      ref.invalidate(rolesProvider(account));
    }
  }

  Widget _roleTile(
    BuildContext context,
    WidgetRef ref,
    RolesListResponse role, {
    required bool assigned,
    required bool canMutate,
    required bool canEdit,
  }) {
    final color = role.color != null ? Color(0xFF000000 | role.color!) : null;
    final actions = <Widget>[
      if (role.isPublic || assigned)
        IconButton(
          tooltip: assigned
              ? t.aria.leaveCommunityRole
              : t.aria.joinCommunityRole,
          onPressed: canMutate
              ? () => _toggleAssigned(context, ref, role, assigned)
              : null,
          icon: Icon(assigned ? Icons.remove_circle_outline : Icons.add),
        ),
      if (canEdit)
        IconButton(
          tooltip: t.aria.editCommunityRole,
          onPressed: canMutate ? () => _editRole(context, ref, role) : null,
          icon: const Icon(Icons.edit_outlined),
        ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        border: color != null
            ? BorderDirectional(start: BorderSide(color: color, width: 4.0))
            : null,
      ),
      child: ListTile(
        leading: role.iconUrl != null
            ? ImageWidget(
                url: role.iconUrl.toString(),
                width: 32.0,
                height: 32.0,
              )
            : const Icon(Icons.badge_outlined),
        title: Text(role.name),
        subtitle: Text(
          [
            if ((role.description ?? '').isNotEmpty) role.description!,
            t.misskey.nUsers(n: role.usersCount),
            if (!role.isPublic) t.misskey.private,
          ].join(' · '),
        ),
        trailing: actions.isEmpty
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpoints = ref.watch(endpointsNotifierProvider(account.host)).value;
    final supported = endpoints?.contains('roles/add') ?? false;
    final i = ref.watch(iNotifierProvider(account)).value;
    final token = ref.watch(tokenProvider(account));
    final nativeToken = isNativeUserToken(token);
    final canCreate =
        (i?.policies?.canCreateRole ?? false) ||
        (i?.policies?.canAddRoles ?? false);
    final canAssign = i?.policies?.canAddRoles ?? false;
    final roles = supported
        ? ref.watch(communityRolesProvider(account))
        : const AsyncData<List<RolesListResponse>>([]);
    final assignedRoles = supported
        ? ref.watch(assignedCommunityRolesProvider(account))
        : const AsyncData<List<RolesListResponse>>([]);
    final assignedIds =
        assignedRoles.value?.map((role) => role.id).toSet() ?? <String>{};
    return AccountSettingsScaffold(
      account: account,
      selectedDestination: AccountSettingsDestination.communityRoles,
      appBar: AppBar(
        title: Text(t.aria.communityRoles),
        actions: [
          if (supported && canCreate)
            IconButton(
              tooltip: t.aria.createCommunityRole,
              onPressed: nativeToken
                  ? () async {
                      await showDialog<bool>(
                        context: context,
                        builder: (context) =>
                            CommunityRoleEditDialog(account: account),
                      );
                    }
                  : null,
              icon: const Icon(Icons.add),
            ),
        ],
      ),
      body: !supported
          ? Center(child: Text(t.aria.featureNotSupported))
          : ListView(
              children: [
                if (!nativeToken)
                  Center(
                    child: Container(
                      margin: const EdgeInsets.all(8.0),
                      width: maxContentWidth,
                      child: Card(
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Text(t.aria.secureEndpointUnavailable),
                        ),
                      ),
                    ),
                  ),
                switch ((roles, assignedRoles)) {
                  (
                    AsyncValue(value: final roles?),
                    AsyncValue(value: final assigned?),
                  ) =>
                    Builder(
                      builder: (context) {
                        final assignable = roles
                            .where((role) => !assignedIds.contains(role.id))
                            .toList();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24.0,
                                16.0,
                                24.0,
                                4.0,
                              ),
                              child: Text(t.aria.assignedRoles),
                            ),
                            if (assigned.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(t.misskey.nothing),
                                ),
                              )
                            else
                              for (final role in assigned)
                                Center(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8.0,
                                    ),
                                    width: maxContentWidth,
                                    child: Card(
                                      margin: EdgeInsets.zero,
                                      child: _roleTile(
                                        context,
                                        ref,
                                        role,
                                        assigned: true,
                                        canMutate: nativeToken && canAssign,
                                        canEdit:
                                            nativeToken &&
                                            ((role.isOwner ?? false) ||
                                                (i?.isAdmin ?? false)),
                                      ),
                                    ),
                                  ),
                                ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24.0,
                                16.0,
                                24.0,
                                4.0,
                              ),
                              child: Text(t.aria.assignableRoles),
                            ),
                            if (assignable.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(t.misskey.nothing),
                                ),
                              )
                            else
                              for (final role in assignable)
                                Center(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8.0,
                                    ),
                                    width: maxContentWidth,
                                    child: Card(
                                      margin: EdgeInsets.zero,
                                      child: _roleTile(
                                        context,
                                        ref,
                                        role,
                                        assigned: false,
                                        canMutate: nativeToken && canAssign,
                                        canEdit:
                                            nativeToken &&
                                            ((role.isOwner ?? false) ||
                                                (i?.isAdmin ?? false)),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        );
                      },
                    ),
                  (AsyncError(:final error, :final stackTrace), _) ||
                  (_, AsyncError(:final error, :final stackTrace)) => Center(
                    child: Container(
                      width: maxContentWidth,
                      margin: const EdgeInsets.all(16.0),
                      child: ErrorMessage(error: error, stackTrace: stackTrace),
                    ),
                  ),
                  _ => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                },
                const SizedBox(height: 16.0),
              ],
            ),
    );
  }
}
