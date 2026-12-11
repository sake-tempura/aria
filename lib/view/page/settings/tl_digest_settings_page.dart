import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../model/tempura/tl_digest_settings.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../provider/llm/llm_settings_notifier_provider.dart';
import '../../../provider/tempura/tl_digest_service_provider.dart';
import '../../../provider/tempura/tl_digest_settings_notifier_provider.dart';
import '../../../provider/tempura_capabilities_provider.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../dialog/text_field_dialog.dart';
import '../../dialog/user_select_dialog.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/user_preview.dart';

class const TlDigestSettingsPage({super.key, required final Account account})
    extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(
      tempuraTlDigestSettingsNotifierProvider(account),
    );
    final llmSettings = ref.watch(tempuraLlmSettingsNotifierProvider(account));
    final service = ref.watch(tempuraTlDigestServiceProvider(account));
    ref.watch(tempuraCapabilitiesProvider(account));
    final destination = useFuture(
      useMemoized(service.llmDestination, [service, settings, llmSettings]),
    ).data;
    final filterUserIdsKey = settings.userFilterUserIds.join(',');
    final filterUsers = useFuture(
      useMemoized(() async {
        if (settings.userFilterUserIds.isEmpty) {
          return List<UserDetailed>.empty();
        }
        try {
          return await ref
              .read(misskeyProvider(account))
              .users
              .showByIds(
                UsersShowByIdsRequest(userIds: settings.userFilterUserIds),
              );
        } catch (_) {
          return List<UserDetailed>.empty();
        }
      }, [filterUserIdsKey]),
    ).data;

    void update(TempuraTlDigestSettings next) {
      ref
          .read(tempuraTlDigestSettingsNotifierProvider(account).notifier)
          .update(next);
    }

    String visibilityLabel(String value) {
      return switch (value) {
        'public' => t.aria.tlDigestVisibilityPublic,
        'public_non_ltl' => t.aria.tlDigestVisibilityPublicNonLtl,
        'home' => t.aria.tlDigestVisibilityHome,
        'followers' => t.aria.tlDigestVisibilityFollowers,
        _ => value,
      };
    }

    Future<void> editInt({
      required String title,
      required int value,
      required void Function(int value) apply,
    }) async {
      final result = await showTextFieldDialog(
        context,
        title: Text(title),
        initialText: '$value',
        keyboardType: TextInputType.number,
      );
      if (result == null) return;
      final parsed = int.tryParse(result.trim());
      if (parsed != null && parsed > 0) apply(parsed);
    }

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(
        title: Text(t.aria.tlDigestSettings),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => context.push('/tl-digest/$account'),
          ),
        ],
      ),
      body: ListTileTheme(
        data: ListTileThemeData(
          tileColor: Theme.of(context).colorScheme.surface,
        ),
        child: ListView(
          children: [
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          t.aria.tlDigestVisibilities,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                    for (final value in const [
                      'public',
                      'public_non_ltl',
                      'home',
                      'followers',
                    ])
                      CheckboxListTile(
                        value: settings.visibilities.contains(value),
                        title: Text(visibilityLabel(value)),
                        onChanged: (checked) {
                          final next = [...settings.visibilities];
                          if (checked ?? false) {
                            if (!next.contains(value)) next.add(value);
                          } else {
                            next.remove(value);
                          }
                          update(settings.copyWith(visibilities: next));
                        },
                      ),
                    if (settings.visibilities.contains('followers'))
                      SwitchListTile(
                        value:
                            destination != null &&
                            settings.followersConsentDestination == destination,
                        title: Text(t.aria.tlDigestFollowersConsent),
                        subtitle: Text(
                          destination != null &&
                                  settings.followersConsentDestination ==
                                      destination
                              ? t.aria.tlDigestFollowersConsentGranted
                              : '${t.aria.tlDigestFollowersConsentNotGranted}\n${t.aria.tlDigestFollowersConsentDescription}',
                        ),
                        onChanged: destination == null
                            ? null
                            : (checked) async {
                                if (checked) {
                                  final confirmed = await confirm(
                                    context,
                                    title: Text(
                                      t.aria.tlDigestFollowersConsent,
                                    ),
                                    message: t
                                        .aria
                                        .tlDigestFollowersConsentDescription,
                                  );
                                  if (!confirmed) return;
                                }
                                update(
                                  settings.copyWith(
                                    followersConsentDestination: checked
                                        ? destination
                                        : null,
                                  ),
                                );
                              },
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          t.aria.tlDigestCwMode,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                    RadioGroup<String>(
                      groupValue: settings.cwMode,
                      onChanged: (value) {
                        if (value != null) {
                          update(settings.copyWith(cwMode: value));
                        }
                      },
                      child: Column(
                        children: [
                          RadioListTile(
                            value: 'cwOnly',
                            title: Text(t.aria.tlDigestCwModeCwOnly),
                          ),
                          RadioListTile(
                            value: 'exclude',
                            title: Text(t.aria.tlDigestCwModeExclude),
                          ),
                          RadioListTile(
                            value: 'include',
                            title: Text(t.aria.tlDigestCwModeInclude),
                          ),
                        ],
                      ),
                    ),
                    SwitchListTile(
                      value: settings.includeRenotes,
                      title: Text(t.aria.tlDigestIncludeRenotes),
                      onChanged: (value) =>
                          update(settings.copyWith(includeRenotes: value)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: 8.0,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          t.aria.tlDigestUserFilterMode,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                    RadioGroup<String>(
                      groupValue: settings.userFilterMode,
                      onChanged: (value) {
                        if (value != null) {
                          update(settings.copyWith(userFilterMode: value));
                        }
                      },
                      child: Column(
                        children: [
                          RadioListTile(
                            value: 'off',
                            title: Text(t.aria.tlDigestUserFilterOff),
                          ),
                          RadioListTile(
                            value: 'block',
                            title: Text(t.aria.tlDigestUserFilterBlock),
                          ),
                          RadioListTile(
                            value: 'allow',
                            title: Text(t.aria.tlDigestUserFilterAllow),
                          ),
                        ],
                      ),
                    ),
                    if (settings.userFilterMode != 'off') ...[
                      ListTile(
                        leading: const Icon(Icons.person_add),
                        title: Text(t.aria.tlDigestUserIds),
                        subtitle: Text(t.aria.tlDigestUserIdsDescription),
                        trailing: TextButton(
                          onPressed: settings.userFilterUserIds.length >= 100
                              ? null
                              : () async {
                                  final user = await selectUser(
                                    context,
                                    account,
                                    includeSelf: true,
                                  );
                                  if (user == null) return;
                                  if (settings.userFilterUserIds.contains(
                                    user.id,
                                  )) {
                                    return;
                                  }
                                  update(
                                    settings.copyWith(
                                      userFilterUserIds: [
                                        ...settings.userFilterUserIds,
                                        user.id,
                                      ],
                                    ),
                                  );
                                },
                          child: Text(t.misskey.add),
                        ),
                      ),
                      for (final userId in settings.userFilterUserIds)
                        if (filterUsers
                                ?.where((user) => user.id == userId)
                                .firstOrNull
                            case final user?)
                          UserPreview(
                            account: account,
                            user: user,
                            trailing: IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: t.misskey.remove,
                              onPressed: () => update(
                                settings.copyWith(
                                  userFilterUserIds: settings.userFilterUserIds
                                      .where((id) => id != userId)
                                      .toList(),
                                ),
                              ),
                            ),
                          )
                        else
                          ListTile(
                            leading: const Icon(Icons.person_search),
                            title: Text(userId),
                            trailing: IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: t.misskey.remove,
                              onPressed: () => update(
                                settings.copyWith(
                                  userFilterUserIds: settings.userFilterUserIds
                                      .where((id) => id != userId)
                                      .toList(),
                                ),
                              ),
                            ),
                          ),
                    ],
                    SwitchListTile(
                      value: settings.autoGenerate,
                      title: Text(t.aria.tlDigestAutoGenerate),
                      onChanged: (value) =>
                          update(settings.copyWith(autoGenerate: value)),
                    ),
                    ListTile(
                      leading: const Icon(Icons.schedule),
                      title: Text(t.aria.tlDigestAbsenceThreshold),
                      subtitle: Text('${settings.absenceThresholdMinutes}'),
                      onTap: () => editInt(
                        title: t.aria.tlDigestAbsenceThreshold,
                        value: settings.absenceThresholdMinutes,
                        apply: (value) => update(
                          settings.copyWith(absenceThresholdMinutes: value),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.format_list_numbered),
                      title: Text(t.aria.tlDigestMaxNotes),
                      subtitle: Text('${settings.maxNotes}'),
                      onTap: () => editInt(
                        title: t.aria.tlDigestMaxNotes,
                        value: settings.maxNotes,
                        apply: (value) =>
                            update(settings.copyWith(maxNotes: value)),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.edit),
                      title: Text(t.aria.tlDigestPrompt),
                      subtitle: Text(
                        settings.prompt.isEmpty
                            ? t.misskey.notSet
                            : settings.prompt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.navigate_next),
                      onTap: () async {
                        final result = await showTextFieldDialog(
                          context,
                          title: Text(t.aria.tlDigestPrompt),
                          initialText: settings.prompt,
                          minLines: 3,
                          maxLines: null,
                        );
                        if (result != null) {
                          update(settings.copyWith(prompt: result));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
