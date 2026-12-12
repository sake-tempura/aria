import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../model/tempura/llm_settings.dart';
import '../../../provider/llm/llm_service_provider.dart';
import '../../../provider/llm/llm_settings_notifier_provider.dart';
import '../../../provider/tempura_capabilities_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/llm.dart';
import '../../../util/llm_transport.dart';
import '../../dialog/confirmation_dialog.dart';
import '../../dialog/text_field_dialog.dart';
import '../../widget/account_settings_scaffold.dart';

class const LlmSettingsPage({super.key, required final Account account})
    extends ConsumerWidget {
  Future<void> _editApiKey(
    BuildContext context,
    WidgetRef ref,
    String baseUrl,
  ) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.aria.llmApiKey),
        content: TextField(
          controller: controller,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(hintText: t.aria.llmApiKey),
        ),
        actions: [
          TextButton(
            onPressed: () => context.pop(),
            child: Text(t.misskey.cancel),
          ),
          TextButton(
            onPressed: () => context.pop(controller.text.trim()),
            child: Text(t.misskey.save),
          ),
        ],
      ),
    );
    if (result != null) {
      await ref
          .read(tempuraLlmApiKeyNotifierProvider(account, baseUrl).notifier)
          .setKey(result.isEmpty ? null : result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(tempuraLlmSettingsNotifierProvider(account));
    final capabilities = ref.watch(tempuraCapabilitiesProvider(account)).value;
    final apiKey = ref
        .watch(tempuraLlmApiKeyNotifierProvider(account, settings.baseUrl))
        .value;
    void update(TempuraLlmSettings next) {
      ref
          .read(tempuraLlmSettingsNotifierProvider(account).notifier)
          .update(next);
    }

    String promptLabel(String key) {
      return switch (key) {
        tempuraLlmSystemPromptKey => t.aria.llmSystemPrompt,
        tempuraLlmNoteSummaryPromptKey => t.aria.llmNoteSummaryPrompt,
        tempuraLlmProfileSummaryPromptKey => t.aria.llmProfileSummaryPrompt,
        _ => llmTransformationStyleLabel(key),
      };
    }

    Future<void> editPrompt(String key) async {
      final currentSettings = ref.read(
        tempuraLlmSettingsNotifierProvider(account),
      );
      final result = await showTextFieldDialog(
        context,
        title: Text(promptLabel(key)),
        initialText: tempuraLlmPrompt(currentSettings, key),
        minLines: 3,
        maxLines: null,
      );
      if (result == null) return;
      final overrides = Map<String, String>.of(currentSettings.promptOverrides);
      final defaultPrompt = tempuraLlmDefaultPrompts[key] ?? '';
      if (result == defaultPrompt) {
        overrides.remove(key);
      } else {
        overrides[key] = result;
      }
      update(currentSettings.copyWith(promptOverrides: overrides));
    }

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(title: Text(t.aria.llmSettings)),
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
                    ListTile(
                      leading: const Icon(Icons.task_alt),
                      title: Text(t.aria.llmTasks),
                      trailing: const Icon(Icons.navigate_next),
                      onTap: () =>
                          context.push('/settings/accounts/$account/llm/tasks'),
                    ),
                    RadioGroup<TempuraLlmMode>(
                      groupValue: settings.mode,
                      onChanged: (value) async {
                        if (value == null) return;
                        if (value == TempuraLlmMode.serverRelayedUser &&
                            settings.serverRelayedAcknowledgedAt == null) {
                          final confirmed = await confirm(
                            context,
                            title: Text(t.aria.llmServerRelayedPrivacyTitle),
                            message: t.aria.llmServerRelayedPrivacyDescription,
                          );
                          if (!confirmed) return;
                          update(
                            settings.copyWith(
                              mode: value,
                              serverRelayedAcknowledgedAt: DateTime.now(),
                            ),
                          );
                          return;
                        }
                        update(settings.copyWith(mode: value));
                      },
                      child: Column(
                        children: [
                          RadioListTile<TempuraLlmMode>(
                            value: TempuraLlmMode.server,
                            enabled: capabilities?.serverLlm ?? false,
                            title: Text(t.aria.llmServerMode),
                            subtitle: Text(
                              (capabilities?.serverLlm ?? false)
                                  ? t.aria.llmServerModeDescription
                                  : t.aria.llmServerModeUnavailable,
                            ),
                          ),
                          RadioListTile<TempuraLlmMode>(
                            value: TempuraLlmMode.direct,
                            title: Text(t.aria.llmDirectMode),
                            subtitle: Text(t.aria.llmDirectModeDescription),
                          ),
                          RadioListTile<TempuraLlmMode>(
                            value: TempuraLlmMode.serverRelayedUser,
                            enabled: capabilities?.relayedUserLlm ?? false,
                            title: Text(t.aria.llmServerRelayedMode),
                            subtitle: Text(
                              (capabilities?.relayedUserLlm ?? false)
                                  ? t.aria.llmServerRelayedModeDescription
                                  : t.aria.llmServerModeUnavailable,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isUserConfiguredLlmMode(settings.mode)) ...[
                      ListTile(
                        leading: const Icon(Icons.link),
                        title: Text(t.aria.llmBaseUrl),
                        subtitle: Text(
                          settings.baseUrl.isEmpty
                              ? t.misskey.notSet
                              : settings.baseUrl,
                        ),
                        trailing: const Icon(Icons.navigate_next),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmBaseUrl),
                            initialText: settings.baseUrl,
                          );
                          if (result != null) {
                            update(settings.copyWith(baseUrl: result.trim()));
                          }
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.key),
                        title: Text(t.aria.llmApiKey),
                        subtitle: Text(
                          apiKey == null || apiKey.isEmpty
                              ? t.misskey.notSet
                              : '••••••••',
                        ),
                        trailing: const Icon(Icons.navigate_next),
                        onTap: () =>
                            _editApiKey(context, ref, settings.baseUrl),
                      ),
                    ],
                    if (settings.mode == TempuraLlmMode.serverRelayedUser)
                      ListTile(
                        leading: Icon(
                          settings.serverRelayedAcknowledgedAt != null
                              ? Icons.privacy_tip
                              : Icons.warning,
                        ),
                        title: Text(t.aria.llmServerRelayedPrivacyTitle),
                        subtitle: Text(
                          settings.serverRelayedAcknowledgedAt != null
                              ? t.aria.llmPrivacyAcknowledged
                              : t.aria.llmServerRelayedPrivacyDescription,
                        ),
                        onTap: () async {
                          final confirmed = await confirm(
                            context,
                            title: Text(t.aria.llmServerRelayedPrivacyTitle),
                            message: t.aria.llmServerRelayedPrivacyDescription,
                          );
                          if (confirmed) {
                            update(
                              settings.copyWith(
                                serverRelayedAcknowledgedAt: DateTime.now(),
                              ),
                            );
                          }
                        },
                      ),
                    ListTile(
                      leading: const Icon(Icons.smart_toy),
                      title: Text(t.aria.llmModel),
                      subtitle: Text(
                        settings.model.isEmpty
                            ? t.misskey.notSet
                            : settings.model,
                      ),
                      trailing: const Icon(Icons.navigate_next),
                      onTap: () async {
                        final result = await showTextFieldDialog(
                          context,
                          title: Text(t.aria.llmModel),
                          initialText: settings.model,
                        );
                        if (result != null) {
                          update(settings.copyWith(model: result.trim()));
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.list),
                      title: Text(t.aria.fetchLlmModels),
                      onTap: () async {
                        final models = await futureWithDialog(
                          context,
                          ref.read(tempuraLlmServiceProvider(account)).models(),
                        );
                        if (!context.mounted || models == null) return;
                        await showDialog<void>(
                          context: context,
                          builder: (context) {
                            String hintsFor(NotesLlmModel model) {
                              final imageSupport = detectLlmImageInputSupport(
                                model,
                              );
                              final reasoningSupport =
                                  detectLlmReasoningSupport(model);
                              return [
                                switch (imageSupport) {
                                  LlmImageInputSupport.supported =>
                                    t.aria.llmModelImageSupported,
                                  LlmImageInputSupport.unsupported =>
                                    t.aria.llmModelImageUnsupported,
                                  LlmImageInputSupport.unknown => null,
                                },
                                switch (reasoningSupport) {
                                  LlmReasoningSupport.supported =>
                                    t.aria.llmModelReasoningSupported,
                                  LlmReasoningSupport.unsupported =>
                                    t.aria.llmModelReasoningUnsupported,
                                  LlmReasoningSupport.unknown => null,
                                },
                              ].whereType<String>().join('\n');
                            }

                            return SimpleDialog(
                              title: Text(t.aria.llmModel),
                              children: [
                                for (final model in models)
                                  SimpleDialogOption(
                                    onPressed: () {
                                      update(
                                        settings.copyWith(model: model.id),
                                      );
                                      context.pop();
                                    },
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(model.id),
                                        if (hintsFor(model) case final hints
                                            when hints.isNotEmpty)
                                          Text(
                                            hints,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                    if (settings.mode == TempuraLlmMode.direct) ...[
                      ListTile(
                        leading: const Icon(Icons.thermostat),
                        title: Text(t.aria.llmTemperature),
                        subtitle: Text(
                          settings.temperature?.toString() ?? t.misskey.notSet,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmTemperature),
                            initialText: settings.temperature?.toString() ?? '',
                          );
                          if (result == null) return;
                          update(
                            settings.copyWith(
                              temperature: double.tryParse(result.trim()),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.output),
                        title: Text(t.aria.llmMaxOutputTokens),
                        subtitle: Text(
                          settings.maxOutputTokens?.toString() ??
                              t.misskey.notSet,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmMaxOutputTokens),
                            initialText:
                                settings.maxOutputTokens?.toString() ?? '',
                          );
                          if (result == null) return;
                          update(
                            settings.copyWith(
                              maxOutputTokens: int.tryParse(result.trim()),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.percent),
                        title: Text(t.aria.llmTopP),
                        subtitle: Text(
                          settings.topP?.toString() ?? t.misskey.notSet,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmTopP),
                            initialText: settings.topP?.toString() ?? '',
                          );
                          if (result == null) return;
                          update(
                            settings.copyWith(
                              topP: double.tryParse(result.trim()),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.repeat),
                        title: Text(t.aria.llmPresencePenalty),
                        subtitle: Text(
                          settings.presencePenalty?.toString() ??
                              t.misskey.notSet,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmPresencePenalty),
                            initialText:
                                settings.presencePenalty?.toString() ?? '',
                          );
                          if (result == null) return;
                          update(
                            settings.copyWith(
                              presencePenalty: double.tryParse(result.trim()),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.repeat_one),
                        title: Text(t.aria.llmFrequencyPenalty),
                        subtitle: Text(
                          settings.frequencyPenalty?.toString() ??
                              t.misskey.notSet,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmFrequencyPenalty),
                            initialText:
                                settings.frequencyPenalty?.toString() ?? '',
                          );
                          if (result == null) return;
                          update(
                            settings.copyWith(
                              frequencyPenalty: double.tryParse(result.trim()),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.pin),
                        title: Text(t.aria.llmSeed),
                        subtitle: Text(
                          settings.seed?.toString() ?? t.misskey.notSet,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmSeed),
                            initialText: settings.seed?.toString() ?? '',
                          );
                          if (result == null) return;
                          update(
                            settings.copyWith(
                              seed: int.tryParse(result.trim()),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.psychology),
                        title: Text(t.aria.llmReasoningEffort),
                        subtitle: Text(
                          settings.reasoningEffort.isEmpty
                              ? t.misskey.notSet
                              : settings.reasoningEffort,
                        ),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmReasoningEffort),
                            initialText: settings.reasoningEffort,
                          );
                          if (result != null) {
                            update(
                              settings.copyWith(reasoningEffort: result.trim()),
                            );
                          }
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.tune),
                        title: Text(t.aria.llmAdditionalParameters),
                        subtitle: Text(
                          settings.additionalParametersJson.isEmpty
                              ? t.misskey.notSet
                              : settings.additionalParametersJson,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.navigate_next),
                        onTap: () async {
                          final result = await showTextFieldDialog(
                            context,
                            title: Text(t.aria.llmAdditionalParameters),
                            initialText: settings.additionalParametersJson,
                            minLines: 3,
                            maxLines: null,
                          );
                          if (result != null) {
                            update(
                              settings.copyWith(
                                additionalParametersJson: result.trim(),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                    SwitchListTile(
                      secondary: const Icon(Icons.photo_library),
                      title: Text(t.aria.llmUseMedia),
                      value: settings.useMedia,
                      onChanged: (value) =>
                          update(settings.copyWith(useMedia: value)),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.image),
                      title: Text(t.aria.assumeImageInputCapable),
                      value: settings.assumeImageInputCapable,
                      onChanged: (value) => update(
                        settings.copyWith(assumeImageInputCapable: value),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          t.aria.llmPromptSettings,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                      ),
                    ),
                    for (final key in [
                      tempuraLlmSystemPromptKey,
                      tempuraLlmNoteSummaryPromptKey,
                      tempuraLlmProfileSummaryPromptKey,
                      ...tempuraLlmTransformationPromptKeys,
                    ])
                      ListTile(
                        leading: const Icon(Icons.edit_note),
                        title: Text(promptLabel(key)),
                        subtitle: Text(
                          tempuraLlmPrompt(settings, key).isEmpty
                              ? t.misskey.notSet
                              : tempuraLlmPrompt(settings, key),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.navigate_next),
                        onTap: () => editPrompt(key),
                      ),
                    ListTile(
                      leading: Icon(
                        settings.privacyAcknowledgedAt != null
                            ? Icons.privacy_tip
                            : Icons.warning,
                      ),
                      title: Text(t.aria.llmPrivacy),
                      subtitle: Text(
                        settings.privacyAcknowledgedAt != null
                            ? t.aria.llmPrivacyAcknowledged
                            : t.aria.llmPrivacyDescription,
                      ),
                      onTap: () async {
                        final confirmed = await confirm(
                          context,
                          title: Text(t.aria.llmPrivacy),
                          message: t.aria.llmPrivacyDescription,
                        );
                        if (confirmed) {
                          update(
                            settings.copyWith(
                              privacyAcknowledgedAt: DateTime.now(),
                            ),
                          );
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
