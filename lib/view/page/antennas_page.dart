import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/antenna_settings.dart';
import '../../provider/api/antennas_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/meta_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/antenna_import_export.dart';
import '../../util/copy_text.dart';
import '../../util/future_with_dialog.dart';
import '../dialog/antenna_settings_dialog.dart';
import '../dialog/message_dialog.dart';
import '../dialog/text_field_dialog.dart';
import '../widget/error_message.dart';
import '../widget/haptic_feedback_refresh_indicator.dart';

String _skipReasonText(AntennaImportSkipReason reason) {
  return switch (reason) {
    AntennaImportSkipReason.invalidShape =>
      t.aria.antennaImportSkipInvalidShape,
    AntennaImportSkipReason.emptyKeywords =>
      t.aria.antennaImportSkipEmptyKeywords,
    AntennaImportSkipReason.keywordLimitExceeded =>
      t.aria.antennaImportSkipKeywordLimitExceeded,
    AntennaImportSkipReason.invalidRegex =>
      t.aria.antennaImportSkipInvalidRegex,
    AntennaImportSkipReason.createFailed =>
      t.aria.antennaImportSkipCreateFailed,
  };
}

class const AntennasPage({super.key, required final Account account})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final antennas = ref.watch(antennasNotifierProvider(account));
    final i = ref.watch(iNotifierProvider(account)).value;
    final canImportAntennas = i?.policies?.canImportAntennas ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.misskey.antennas),
        actions: [
          IconButton(
            tooltip: t.misskey.import,
            onPressed: !canImportAntennas
                ? null
                : () async {
                    final input = await showTextFieldDialog(
                      context,
                      title: Text(t.misskey.import),
                      maxLines: 10,
                    );
                    if (!context.mounted || input == null || input.isEmpty) {
                      return;
                    }
                    final AntennaImportPlan plan;
                    try {
                      plan = parseAntennaImport(input);
                    } catch (_) {
                      await showMessageDialog(context, t.misskey.invalidValue);
                      return;
                    }
                    if (!context.mounted) return;
                    final misskey = ref.read(misskeyProvider(account));
                    final result = await futureWithDialog(
                      context,
                      importAntennas(plan, create: misskey.antennas.create),
                    );
                    if (!context.mounted || result == null) return;
                    ref.invalidate(antennasNotifierProvider(account));
                    final message = StringBuffer(
                      t.aria.antennaImportResult(
                        imported: result.imported,
                        skipped: result.skips.length,
                      ),
                    );
                    for (final skip in result.skips) {
                      message.write(
                        '\n${skip.name}: ${_skipReasonText(skip.reason)}',
                      );
                    }
                    await showMessageDialog(
                      context,
                      message.toString(),
                      icon: const Icon(Icons.info_outline),
                    );
                  },
            icon: const Icon(Icons.paste),
          ),
          IconButton(
            tooltip: t.misskey.export,
            onPressed: () async {
              final misskey = ref.read(misskeyProvider(account));
              final json = await futureWithDialog(context, () async {
                final antennas = await ref.read(
                  antennasNotifierProvider(account).future,
                );
                var localHost = account.host;
                if (antennas.any(
                  (antenna) =>
                      antenna.src == AntennaSource.list &&
                      antenna.userListId != null,
                )) {
                  final meta = await ref.read(
                    metaNotifierProvider(account.host).future,
                  );
                  localHost = meta.uri?.host ?? localHost;
                }
                return await exportAntennasJson(misskey, antennas, localHost);
              }());
              if (!context.mounted || json == null) return;
              await copyToClipboard(context, json);
            },
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
      body: HapticFeedbackRefreshIndicator(
        onRefresh: () => ref.refresh(antennasNotifierProvider(account).future),
        child: switch (antennas) {
          AsyncValue(value: final antennas?) =>
            antennas.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraint) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: constraint.maxHeight,
                        child: Center(child: Text(t.misskey.nothing)),
                      ),
                    ),
                  )
                : ListTileTheme(
                    tileColor: Theme.of(context).colorScheme.surface,
                    child: ListView.separated(
                      itemBuilder: (context, index) => Center(
                        child: Container(
                          margin: EdgeInsets.only(
                            left: 8.0,
                            top: index == 0 ? 8.0 : 0.0,
                            right: 8.0,
                            bottom: index == antennas.length - 1 ? 120.0 : 0.0,
                          ),
                          width: maxContentWidth,
                          child: ListTile(
                            title: Text(antennas[index].name),
                            subtitle: Text(
                              antennas[index].keywords
                                  .map((line) => line.join(' '))
                                  .join(' | '),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: index == 0
                                    ? const Radius.circular(8.0)
                                    : Radius.zero,
                                bottom: index == antennas.length - 1
                                    ? const Radius.circular(8.0)
                                    : Radius.zero,
                              ),
                            ),
                            onTap: () => context.push(
                              '/$account/antennas/${antennas[index].id}',
                            ),
                          ),
                        ),
                      ),
                      separatorBuilder: (context, index) => const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8.0),
                          child: SizedBox(
                            width: maxContentWidth,
                            child: Divider(height: 0.0),
                          ),
                        ),
                      ),
                      itemCount: antennas.length,
                    ),
                  ),
          AsyncValue(:final error?, :final stackTrace) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SafeArea(
              minimum: const EdgeInsets.only(bottom: 120.0),
              child: Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ErrorMessage(error: error, stackTrace: stackTrace),
                ),
              ),
            ),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: t.misskey.createAntenna,
        onPressed: () async {
          final result = await showDialog<AntennaSettings>(
            context: context,
            builder: (context) => AntennaSettingsDialog(account: account),
          );
          if (!context.mounted) return;
          if (result != null) {
            await futureWithDialog(
              context,
              ref
                  .read(antennasNotifierProvider(account).notifier)
                  .create(
                    name: result.name ?? '',
                    src: result.src,
                    userListId: result.userListId,
                    keywords: result.keywords,
                    excludeKeywords: result.excludeKeywords,
                    mustExcludeKeywords: result.mustExcludeKeywords,
                    expression: result.expression,
                    keywordMode: result.keywordMode,
                    onlyFollowers: result.onlyFollowers,
                    users: result.users,
                    caseSensitive: result.caseSensitive,
                    withReplies: result.withReplies,
                    withFile: result.withFile,
                    localOnly: result.localOnly,
                    excludeBots: result.excludeBots,
                    excludeNotesInSensitiveChannel:
                        result.excludeNotesInSensitiveChannel,
                  ),
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
