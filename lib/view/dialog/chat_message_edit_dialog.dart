import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/post_file.dart';
import '../../provider/api/attaches_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/future_with_dialog.dart';
import '../widget/file_picker_sheet.dart';
import '../widget/post_file_thumbnail.dart';

class const ChatMessageEditDialog({
  super.key,
  required final Account account,
  required final ChatMessage message,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController(text: message.text);
    final text = useValueListenable(controller).text;
    final selectedFile = useState<PostFile?>(
      message.file != null ? DrivePostFile.fromDriveFile(message.file!) : null,
    );
    final attachmentRemoved = useState(false);
    final scratchProvider = attachesNotifierProvider(
      account,
      noteId: 'chat-edit-${message.id}',
    );
    ref.watch(scratchProvider);
    final hasAttachment =
        selectedFile.value != null ||
        (message.fileId != null && !attachmentRemoved.value);
    final canSubmit = text.trim().isNotEmpty || hasAttachment;

    Future<void> selectFile() async {
      final result = await showModalBottomSheet<PostFile>(
        context: context,
        builder: (context) => FilePickerSheet(account: account),
        clipBehavior: Clip.hardEdge,
      );
      if (result != null) {
        selectedFile.value = result;
        attachmentRemoved.value = false;
      }
    }

    Future<void> save() async {
      final result = await futureWithDialog(context, () async {
        DriveFile? driveFile;
        switch (selectedFile.value) {
          case DrivePostFile(:final file):
            driveFile = file;
          case final LocalPostFile file:
            final notifier = ref.read(scratchProvider.notifier);
            notifier.removeAll();
            notifier.add(file);
            driveFile = await notifier.upload(0);
          case null:
        }
        final String? fileId;
        if (selectedFile.value != null) {
          fileId = driveFile?.id;
        } else if (attachmentRemoved.value) {
          fileId = null;
        } else {
          fileId = message.fileId;
        }
        await ref
            .read(misskeyProvider(account))
            .chat
            .messages
            .update(
              ChatMessagesUpdateRequest(
                messageId: message.id,
                text: text.trim().isEmpty ? null : text,
                fileId: fileId,
              ),
            );
        return true;
      }());
      if (!context.mounted) return;
      if (result ?? false) {
        context.pop(true);
      }
    }

    return AlertDialog(
      title: Text(t.misskey.edit),
      content: Shortcuts(
        shortcuts: disablingTextShortcuts,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8.0,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: null,
              decoration: InputDecoration(hintText: t.misskey.inputMessageHere),
            ),
            if (selectedFile.value case final file?)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PostFileThumbnail(
                  file: file,
                  width: 48.0,
                  height: 48.0,
                ),
                title: Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: t.misskey.deleteFile,
                  onPressed: () {
                    selectedFile.value = null;
                    attachmentRemoved.value = true;
                  },
                  icon: const Icon(Icons.close),
                ),
              )
            else ...[
              if (message.fileId != null && !attachmentRemoved.value)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.insert_drive_file),
                  title: Text(
                    message.fileId!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: t.misskey.deleteFile,
                    onPressed: () => attachmentRemoved.value = true,
                    icon: const Icon(Icons.close),
                  ),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.add_photo_alternate),
                title: Text(t.misskey.attachFile),
                onTap: selectFile,
              ),
            ],
            if (selectedFile.value != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: selectFile,
                  icon: const Icon(Icons.swap_horiz),
                  label: Text(t.misskey.selectFile),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(t.misskey.cancel),
        ),
        FilledButton(
          onPressed: canSubmit ? save : null,
          child: Text(t.misskey.save),
        ),
      ],
      scrollable: true,
    );
  }
}
