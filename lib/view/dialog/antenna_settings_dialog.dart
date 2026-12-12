import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/shortcuts.dart';
import '../../extension/user_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/antenna_settings.dart';
import '../../provider/api/endpoint_parameters_provider.dart';
import '../../provider/api/endpoints_notifier_provider.dart';
import '../../provider/api/lists_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/antenna_regex_validation.dart';
import '../../util/future_with_dialog.dart';
import '../widget/antenna_source_widget.dart';
import '../widget/mention_widget.dart';
import '../widget/note_widget.dart';
import 'radio_dialog.dart';
import 'user_select_dialog.dart';

class const AntennaSettingsDialog({
  super.key,
  required final Account account,
  final AntennaSettings? settings,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = useState(
      this.settings ?? const AntennaSettings(src: AntennaSource.all),
    );
    String formatKeywords(List<List<String>>? keywords) {
      return keywords?.map((group) => group.join(' ')).join('\n') ?? '';
    }

    final nameController = useTextEditingController(text: this.settings?.name);
    final initialKeywordsText = formatKeywords(this.settings?.keywords);
    final initialExcludeKeywordsText = formatKeywords(
      this.settings?.excludeKeywords,
    );
    final initialMustExcludeKeywordsText = formatKeywords(
      this.settings?.mustExcludeKeywords,
    );
    final keywordsController = useTextEditingController(
      text: initialKeywordsText,
    );
    final excludeKeywordsController = useTextEditingController(
      text: initialExcludeKeywordsText,
    );
    final mustExcludeKeywordsController = useTextEditingController(
      text: initialMustExcludeKeywordsText,
    );
    List<List<String>> parseKeywords(String text) {
      return LineSplitter.split(text.trim())
          .where((line) => line.trim().isNotEmpty)
          .map(
            (line) => line
                .split(' ')
                .map((keyword) => keyword.trim())
                .where((keyword) => keyword.isNotEmpty)
                .toList(),
          )
          .where((group) => group.isNotEmpty)
          .toList();
    }

    List<List<String>>? parseOrOriginalKeywords(
      String text,
      String initialText,
      List<List<String>>? original,
    ) {
      if (this.settings != null && text == initialText) {
        return original;
      }
      return parseKeywords(text);
    }

    AntennaSettings currentSettings() {
      return settings.value.copyWith(
        keywords: parseOrOriginalKeywords(
          keywordsController.text,
          initialKeywordsText,
          this.settings?.keywords,
        ),
        excludeKeywords: parseOrOriginalKeywords(
          excludeKeywordsController.text,
          initialExcludeKeywordsText,
          this.settings?.excludeKeywords,
        ),
        mustExcludeKeywords: parseOrOriginalKeywords(
          mustExcludeKeywordsController.text,
          initialMustExcludeKeywordsText,
          this.settings?.mustExcludeKeywords,
        ),
      );
    }

    final lists = ref.watch(listsNotifierProvider(account)).value;
    final list = lists?.firstWhereOrNull(
      (list) => list.id == settings.value.userListId,
    );
    final params = ref
        .watch(endpointParametersProvider(account, 'antennas/create'))
        .value;
    final theme = Theme.of(context);

    String? regexValidationMessage(AntennaSettings current) {
      if (current.keywordMode != AntennaKeywordMode.regex) return null;
      final fields = [
        (
          current: current.keywords ?? [],
          original: this.settings?.keywords ?? [],
        ),
        (
          current: current.excludeKeywords ?? [],
          original: this.settings?.excludeKeywords ?? [],
        ),
        if (current.expression == 'SCORE')
          (
            current: current.mustExcludeKeywords ?? [],
            original: this.settings?.mustExcludeKeywords ?? [],
          ),
      ];
      AntennaRegexValidationError? error;
      for (final field in fields) {
        final fieldError = validateAntennaRegexGroups(field.current);
        if (fieldError == null) continue;
        final isLimitError =
            fieldError == AntennaRegexValidationError.tooManyGroups ||
            fieldError == AntennaRegexValidationError.tooManyKeywords ||
            fieldError == AntennaRegexValidationError.patternTooLong;
        final grandfathered =
            isLimitError &&
            this.settings != null &&
            measureAntennaRegexLimitExcess(field.current) <=
                measureAntennaRegexLimitExcess(field.original);
        if (!grandfathered) {
          error = fieldError;
          break;
        }
      }
      return switch (error) {
        AntennaRegexValidationError.tooManyGroups =>
          t.aria.antennaRegexTooManyGroups,
        AntennaRegexValidationError.tooManyKeywords =>
          t.aria.antennaRegexTooManyKeywords,
        AntennaRegexValidationError.patternTooLong =>
          t.aria.antennaRegexPatternTooLong,
        AntennaRegexValidationError.repetitionTooLarge =>
          t.aria.antennaRegexRepetitionTooLarge,
        AntennaRegexValidationError.invalidPattern =>
          t.aria.antennaInvalidRegex,
        null => null,
      };
    }

    return AlertDialog(
      title: Text(
        this.settings?.name == null ? t.misskey.createAntenna : t.misskey.edit,
      ),
      content: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Shortcuts(
              shortcuts: disablingTextShortcuts,
              child: TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: t.misskey.name,
                  enabledBorder: theme.inputDecorationTheme.border,
                ),
                onChanged: (value) =>
                    settings.value = settings.value.copyWith(name: value),
                textInputAction: TextInputAction.next,
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
            ),
          ),
          ListTile(
            title: Text(t.misskey.antennaSource),
            subtitle: AntennaSourceWidget(antennaSource: settings.value.src),
            trailing: const Icon(Icons.navigate_next),
            onTap: () async {
              final result = await showRadioDialog(
                context,
                title: Text(t.misskey.antennaSource),
                values: AntennaSource.values,
                initialValue: settings.value.src,
                titleBuilder: (context, antennaSource) =>
                    AntennaSourceWidget(antennaSource: antennaSource),
              );
              if (result != null) {
                settings.value = settings.value.copyWith(src: result);
              }
            },
          ),
          if ((params?.any((param) => param.name == 'keywordMode') ?? false) ||
              settings.value.keywordMode != null)
            ListTile(
              title: Text(t.aria.antennaKeywordMode),
              subtitle: Text(
                settings.value.keywordMode == AntennaKeywordMode.regex
                    ? t.aria.antennaKeywordModeRegex
                    : t.aria.antennaKeywordModeLiteral,
              ),
              trailing: const Icon(Icons.navigate_next),
              onTap: () async {
                final result = await showRadioDialog(
                  context,
                  title: Text(t.aria.antennaKeywordMode),
                  values: AntennaKeywordMode.values,
                  initialValue:
                      settings.value.keywordMode ?? AntennaKeywordMode.literal,
                  titleBuilder: (context, value) => Text(
                    value == AntennaKeywordMode.regex
                        ? t.aria.antennaKeywordModeRegex
                        : t.aria.antennaKeywordModeLiteral,
                  ),
                );
                if (result != null) {
                  settings.value = settings.value.copyWith(keywordMode: result);
                }
              },
            ),
          if ((params?.any((param) => param.name == 'expression') ?? false) ||
              settings.value.expression != null)
            SwitchListTile(
              title: Text(t.aria.antennaScoreMode),
              subtitle: Text(t.aria.antennaScoreModeDescription),
              value: settings.value.expression == 'SCORE',
              onChanged: (value) => settings.value = settings.value.copyWith(
                expression: value ? 'SCORE' : null,
              ),
            ),
          if ((params?.any((param) => param.name == 'onlyFollowers') ??
                  false) ||
              settings.value.onlyFollowers != null)
            SwitchListTile(
              title: Text(t.aria.antennaOnlyFollowers),
              value: settings.value.onlyFollowers ?? false,
              onChanged: (value) => settings.value = settings.value.copyWith(
                onlyFollowers: value,
              ),
            ),
          if (settings.value.src == AntennaSource.list)
            ListTile(
              title: Text(t.misskey.userList),
              subtitle: Text(
                settings.value.userListId != null
                    ? list?.name ?? ''
                    : t.misskey.notSet,
              ),
              trailing: settings.value.userListId != null
                  ? IconButton(
                      onPressed: () => settings.value = settings.value.copyWith(
                        userListId: null,
                      ),
                      icon: const Icon(Icons.close),
                    )
                  : const Icon(Icons.navigate_next),
              onTap: () async {
                final lists = await futureWithDialog(
                  ref.context,
                  ref.read(listsNotifierProvider(account).future),
                );
                if (!ref.context.mounted) return;
                if (lists == null) return;
                final result = await showRadioDialog(
                  context,
                  title: Text(t.misskey.selectList),
                  values: lists,
                  initialValue: list,
                  titleBuilder: (context, list) => Text(list.name ?? ''),
                );
                if (result != null) {
                  settings.value = settings.value.copyWith(
                    userListId: result.id,
                  );
                }
              },
            ),
          if (settings.value.src
              case AntennaSource.users || AntennaSource.usersBlackList)
            ListTile(
              title: Text(t.misskey.users),
              subtitle: Wrap(
                spacing: 4.0,
                runSpacing: 4.0,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ...?settings.value.users?.mapIndexed((index, user) {
                    final acct =
                        (user.startsWith('@') ? user.substring(1) : user).split(
                          '@',
                        );
                    final username = acct[0];
                    final host = acct.elementAtOrNull(1) ?? account.host;
                    return MentionWidget(
                      account: account,
                      username: username,
                      host: host,
                      onDeleted: () {
                        final users = settings.value.users;
                        if (users == null) return;
                        settings.value = settings.value.copyWith(
                          users: [
                            ...users.sublist(0, index),
                            ...users.sublist(index + 1),
                          ],
                        );
                      },
                    );
                  }),
                  TextButton.icon(
                    onPressed: () async {
                      final result = await selectUser(
                        context,
                        account,
                        includeSelf: true,
                        localOnly: settings.value.localOnly ?? false,
                      );
                      if (result != null) {
                        settings.value = settings.value.copyWith(
                          users: [...?settings.value.users, result.acct],
                        );
                      }
                    },
                    icon: const Icon(Icons.add),
                    label: Text(t.misskey.addUser),
                  ),
                ],
              ),
            ),
          SwitchListTile(
            title: Text(t.misskey.antennaExcludeBots),
            value: settings.value.excludeBots ?? false,
            onChanged: (value) =>
                settings.value = settings.value.copyWith(excludeBots: value),
          ),
          SwitchListTile(
            title: Text(t.misskey.withReplies),
            value: settings.value.withReplies ?? false,
            onChanged: (value) =>
                settings.value = settings.value.copyWith(withReplies: value),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Shortcuts(
              shortcuts: disablingTextShortcuts,
              child: TextField(
                controller: keywordsController,
                decoration: InputDecoration(
                  labelText: t.misskey.antennaKeywords,
                  helperText: t.misskey.antennaKeywordsDescription,
                  enabledBorder: theme.inputDecorationTheme.border,
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Shortcuts(
              shortcuts: disablingTextShortcuts,
              child: TextField(
                controller: excludeKeywordsController,
                decoration: InputDecoration(
                  labelText: t.misskey.antennaExcludeKeywords,
                  helperText: t.misskey.antennaKeywordsDescription,
                  enabledBorder: theme.inputDecorationTheme.border,
                  alignLabelWithHint: true,
                ),
                minLines: 3,
                maxLines: 10,
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
            ),
          ),
          if ((params?.any((param) => param.name == 'mustExcludeKeywords') ??
                  false) ||
              settings.value.mustExcludeKeywords != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Shortcuts(
                shortcuts: disablingTextShortcuts,
                child: TextField(
                  controller: mustExcludeKeywordsController,
                  decoration: InputDecoration(
                    labelText: t.aria.antennaMustExcludeKeywords,
                    helperText: t.misskey.antennaKeywordsDescription,
                    enabledBorder: theme.inputDecorationTheme.border,
                    alignLabelWithHint: true,
                  ),
                  minLines: 3,
                  maxLines: 10,
                  onTapOutside: (_) => primaryFocus?.unfocus(),
                ),
              ),
            ),
          SwitchListTile(
            title: Text(t.misskey.localOnly),
            value: settings.value.localOnly ?? false,
            onChanged: (value) =>
                settings.value = settings.value.copyWith(localOnly: value),
          ),
          SwitchListTile(
            title: Text(t.misskey.caseSensitive),
            value: settings.value.caseSensitive ?? false,
            onChanged: (value) =>
                settings.value = settings.value.copyWith(caseSensitive: value),
          ),
          SwitchListTile(
            title: Text(t.misskey.withFileAntenna),
            value: settings.value.withFile ?? false,
            onChanged: (value) =>
                settings.value = settings.value.copyWith(withFile: value),
          ),
          if (this.settings?.excludeNotesInSensitiveChannel != null ||
              (params?.any(
                    (param) => param.name == 'excludeNotesInSensitiveChannel',
                  ) ??
                  false))
            SwitchListTile(
              title: Text(t.misskey.excludeNotesInSensitiveChannel),
              value: settings.value.excludeNotesInSensitiveChannel ?? false,
              onChanged: (value) => settings.value = settings.value.copyWith(
                excludeNotesInSensitiveChannel: value,
              ),
            ),
        ],
      ),
      actions: [
        if (ref
                .watch(endpointsNotifierProvider(account.host))
                .value
                ?.contains('antennas/test') ??
            false)
          ElevatedButton(
            onPressed: () async {
              final current = currentSettings();
              final notes = await futureWithDialog(
                context,
                ref
                    .read(misskeyProvider(account))
                    .antennas
                    .test(
                      AntennasTestRequest(
                        src: current.src ?? AntennaSource.all,
                        userListId: current.userListId,
                        keywords: current.keywords ?? [],
                        excludeKeywords: current.excludeKeywords ?? [],
                        mustExcludeKeywords: current.mustExcludeKeywords,
                        expression: current.expression,
                        keywordMode: current.keywordMode,
                        users: current.users ?? [],
                        caseSensitive: current.caseSensitive ?? false,
                        localOnly: current.localOnly,
                        excludeBots: current.excludeBots,
                        withReplies: current.withReplies ?? false,
                        withFile: current.withFile ?? false,
                        excludeNotesInSensitiveChannel:
                            current.excludeNotesInSensitiveChannel,
                        onlyFollowers: current.onlyFollowers,
                        limit: 20,
                      ),
                    )
                    .then((notes) => notes.toList()),
              );
              if (!context.mounted || notes == null) return;
              await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(t.aria.testAntenna),
                  content: SizedBox(
                    width: 600.0,
                    height: 500.0,
                    child: notes.isEmpty
                        ? Center(child: Text(t.misskey.noNotes))
                        : ListView.builder(
                            itemCount: notes.length,
                            itemBuilder: (context, index) => NoteWidget(
                              account: account,
                              noteId: notes[index].id,
                              note: notes[index],
                            ),
                          ),
                  ),
                ),
              );
            },
            child: Text(t.aria.testAntenna),
          ),
        ElevatedButton(
          onPressed: () async {
            final current = currentSettings();
            final validationMessage = regexValidationMessage(current);
            if (validationMessage != null) {
              await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(t.misskey.error),
                  content: Text(validationMessage),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(t.misskey.close),
                    ),
                  ],
                ),
              );
              return;
            }
            if (context.mounted) context.pop(current);
          },
          child: Text(t.misskey.save),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
            backgroundColor: theme.colorScheme.surfaceContainerLowest,
          ),
          onPressed: () => context.pop(),
          child: Text(t.misskey.cancel),
        ),
      ],
      scrollable: true,
    );
  }
}
