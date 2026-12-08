import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/antenna_settings.dart';
import '../../model/post_file.dart';
import '../../provider/account_settings_notifier_provider.dart';
import '../../provider/api/antennas_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/future_with_dialog.dart';
import '../dialog/antenna_settings_dialog.dart';
import '../dialog/message_dialog.dart';
import '../widget/error_message.dart';
import '../widget/file_picker_sheet.dart';
import '../widget/haptic_feedback_refresh_indicator.dart';

class const AntennasPage({super.key, required final Account account})
    extends ConsumerWidget {
  Future<void> _exportAntennas(BuildContext context, WidgetRef ref) async {
    final requested = await futureWithDialog(
      context,
      ref.read(misskeyProvider(account)).i.exportAntennas().then((_) => true),
    );
    if (requested != true || !context.mounted) return;
    await showMessageDialog(
      context,
      t.misskey.exportRequested,
      icon: const Icon(Icons.info_outline),
    );
  }

  Future<void> _importAntennas(BuildContext context, WidgetRef ref) async {
    final result = await showModalBottomSheet<PostFile>(
      context: context,
      builder: (context) =>
          FilePickerSheet(account: account, type: FileType.any),
      clipBehavior: Clip.hardEdge,
    );
    if (!context.mounted || result == null) return;
    final misskey = ref.read(misskeyProvider(account));
    final folderId = ref
        .read(accountSettingsNotifierProvider(account))
        .uploadFolder;
    final DriveFile? driveFile;
    switch (result) {
      case LocalPostFile(:final file):
        driveFile = await futureWithDialog(
          context,
          misskey.drive.files.create(
            DriveFilesCreateRequest(folderId: folderId, force: true),
            file,
          ),
        );
      case DrivePostFile(:final file):
        driveFile = file;
    }
    if (!context.mounted || driveFile == null) return;
    final requested = await futureWithDialog(
      context,
      misskey.i
          .importAntennas(IImportAntennasRequest(fileId: driveFile.id))
          .then((_) => true),
    );
    if (requested != true || !context.mounted) return;
    await showMessageDialog(
      context,
      t.misskey.importRequested,
      icon: const Icon(Icons.info_outline),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final antennas = ref.watch(antennasNotifierProvider(account));
    final i = ref.watch(iNotifierProvider(account)).value;
    final canImport =
        (i?.policies?.canImportAntennas ?? false) && i?.movedTo == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.misskey.antennas),
        actions: [
          if (canImport)
            IconButton(
              tooltip: t.misskey.import,
              onPressed: () => _importAntennas(context, ref),
              icon: const Icon(Icons.upload),
            ),
          IconButton(
            tooltip: t.misskey.export,
            onPressed: () => _exportAntennas(context, ref),
            icon: const Icon(Icons.download),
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
