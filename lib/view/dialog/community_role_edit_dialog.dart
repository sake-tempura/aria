import 'package:file_picker/file_picker.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/community_roles_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/api/roles_provider.dart';
import '../../util/future_with_dialog.dart';
import '../page/drive_page.dart';
import '../widget/image_widget.dart';
import 'color_picker_dialog.dart';

String? roleColorToHex(int? color) {
  return color == null ? null : '#${color.toRadixString(16).padLeft(6, '0')}';
}

class const CommunityRoleEditDialog({
  super.key,
  required final Account account,
  final RolesListResponse? role,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameController = useTextEditingController(text: role?.name ?? '');
    final descriptionController = useTextEditingController(
      text: role?.description ?? '',
    );
    final nameValue = useValueListenable(nameController);
    final color = useState<Color?>(
      role?.color != null ? Color(0xFF000000 | role!.color!) : null,
    );
    final iconUrl = useState<String?>(role?.iconUrl?.toString());
    final isPublic = useState(role?.isPublic ?? false);

    Future<void> selectIcon() async {
      final file = await showDialog<DriveFile>(
        context: context,
        builder: (context) =>
            DrivePage(account: account, selectFile: true, type: FileType.image),
      );
      if (file != null && file.type.startsWith('image/')) {
        iconUrl.value = file.url;
      }
    }

    Future<void> submit() async {
      final colorHex = color.value == null
          ? null
          : '#${(color.value!.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
      final requestColor = role == null ? colorHex ?? '#000000' : colorHex;
      final future = role == null
          ? ref
                .read(misskeyProvider(account))
                .roles
                .add(
                  RolesAddRequest(
                    name: nameController.text.trim(),
                    description: descriptionController.text,
                    color: requestColor,
                    iconUrl: iconUrl.value,
                    isPublic: isPublic.value,
                  ),
                )
          : ref
                .read(misskeyProvider(account))
                .roles
                .update(
                  RolesUpdateRequest(
                    roleId: role!.id,
                    name: nameController.text.trim(),
                    description: descriptionController.text,
                    color: requestColor,
                    iconUrl: iconUrl.value,
                    isPublic: isPublic.value,
                  ),
                );
      final result = await futureWithDialog(context, future.then((_) => true));
      if (!context.mounted || result != true) return;
      ref.invalidate(communityRolesProvider(account));
      ref.invalidate(assignedCommunityRolesProvider(account));
      ref.invalidate(rolesProvider(account));
      context.pop(true);
    }

    return AlertDialog(
      title: Text(
        role == null ? t.aria.createCommunityRole : t.aria.editCommunityRole,
      ),
      content: SizedBox(
        width: 420.0,
        child: Shortcuts(
          shortcuts: disablingTextShortcuts,
          child: ListView(
            shrinkWrap: true,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: t.misskey.name),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: descriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(labelText: t.misskey.description),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: color.value ?? Colors.transparent,
                  child: color.value == null ? const Icon(Icons.palette) : null,
                ),
                title: Text(t.misskey.color),
                subtitle: Text(
                  color.value == null
                      ? t.misskey.notSet
                      : '#${(color.value!.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
                ),
                trailing: const Icon(Icons.navigate_next),
                onTap: () async {
                  final result = await showColorPickerDialog(
                    context,
                    initialColor: color.value,
                    showAlpha: false,
                  );
                  if (result != null) {
                    color.value = result;
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: iconUrl.value != null
                    ? ImageWidget(url: iconUrl.value, width: 40.0, height: 40.0)
                    : const Icon(Icons.image_outlined),
                title: Text(t.misskey.selectFile),
                subtitle: iconUrl.value != null
                    ? Text(
                        iconUrl.value!.split('/').last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Text(t.misskey.notSet),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (iconUrl.value != null)
                      IconButton(
                        tooltip: t.misskey.delete,
                        onPressed: () => iconUrl.value = null,
                        icon: const Icon(Icons.clear),
                      ),
                    const Icon(Icons.navigate_next),
                  ],
                ),
                onTap: selectIcon,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.aria.publicRole),
                value: isPublic.value,
                onChanged: (value) => isPublic.value = value,
              ),
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: nameValue.text.trim().isEmpty ? null : submit,
          child: Text(role == null ? t.misskey.create : t.misskey.save),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.primary,
            backgroundColor: Theme.of(context)
                .colorScheme
                .surfaceContainerLowest,
          ),
          onPressed: () => context.pop(),
          child: Text(t.misskey.cancel),
        ),
      ],
    );
  }
}
