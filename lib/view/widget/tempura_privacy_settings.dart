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
import '../../util/future_with_dialog.dart';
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
        if ((ref
                    .watch(endpointsNotifierProvider(account.host))
                    .value
                    ?.contains('i/profile-counts-control') ??
                false) &&
            (i.policies?.canUpdateCounters ?? false))
          ListTile(
            leading: const Icon(Icons.pin),
            title: Text(t.aria.profileCountsControl),
            subtitle: Text(t.aria.profileCountsControlDescription),
            trailing: const Icon(Icons.navigate_next),
            onTap: () async {
              final followersController = TextEditingController();
              final followingController = TextEditingController();
              final notesController = TextEditingController();
              final result = await showDialog<IProfileCountsControlRequest>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(t.aria.profileCountsControl),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: followersController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: t.misskey.followers,
                        ),
                      ),
                      TextField(
                        controller: followingController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: t.misskey.following,
                        ),
                      ),
                      TextField(
                        controller: notesController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: t.misskey.notes),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => context.pop(),
                      child: Text(t.misskey.cancel),
                    ),
                    FilledButton(
                      onPressed: () {
                        int? parse(String value) {
                          final parsed = int.tryParse(value.trim());
                          return parsed != null && parsed >= 0 ? parsed : null;
                        }

                        final followers = parse(followersController.text);
                        final following = parse(followingController.text);
                        final notes = parse(notesController.text);
                        final invalid =
                            (followersController.text.trim().isNotEmpty &&
                                followers == null) ||
                            (followingController.text.trim().isNotEmpty &&
                                following == null) ||
                            (notesController.text.trim().isNotEmpty &&
                                notes == null);
                        if (invalid ||
                            (followers == null &&
                                following == null &&
                                notes == null)) {
                          return;
                        }
                        context.pop(
                          IProfileCountsControlRequest(
                            followersCount: followers,
                            followingCount: following,
                            notesCount: notes,
                          ),
                        );
                      },
                      child: Text(t.misskey.save),
                    ),
                  ],
                ),
              );
              if (!context.mounted || result == null) return;
              await update(
                ref
                    .read(misskeyProvider(account))
                    .i
                    .profileCountsControl(result),
              );
              ref.invalidate(iNotifierProvider(account));
            },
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
