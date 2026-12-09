import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';

class const ProfileCountsDialog({
  super.key,
  required final int initialFollowersCount,
  required final int initialFollowingCount,
  required final int initialNotesCount,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final followersController = useTextEditingController(
      text: initialFollowersCount.toString(),
    );
    final followingController = useTextEditingController(
      text: initialFollowingCount.toString(),
    );
    final notesController = useTextEditingController(
      text: initialNotesCount.toString(),
    );
    final errorText = useState<String?>(null);
    final theme = Theme.of(context);

    IProfileCountsControlRequest? buildRequest() {
      final followersCount = int.tryParse(followersController.text);
      final followingCount = int.tryParse(followingController.text);
      final notesCount = int.tryParse(notesController.text);
      if (followersCount == null ||
          followingCount == null ||
          notesCount == null) {
        errorText.value = t.aria.profileCountsInvalid;
        return null;
      }
      if (followersCount == initialFollowersCount &&
          followingCount == initialFollowingCount &&
          notesCount == initialNotesCount) {
        errorText.value = t.aria.profileCountsUnchanged;
        return null;
      }
      errorText.value = null;
      return IProfileCountsControlRequest(
        followersCount: followersCount == initialFollowersCount
            ? null
            : followersCount,
        followingCount: followingCount == initialFollowingCount
            ? null
            : followingCount,
        notesCount: notesCount == initialNotesCount ? null : notesCount,
      );
    }

    InputDecoration decoration(String label) {
      return InputDecoration(
        labelText: label,
        enabledBorder: theme.inputDecorationTheme.border,
      );
    }

    return AlertDialog(
      title: Text(t.aria.profileCountsControl),
      content: Shortcuts(
        shortcuts: disablingTextShortcuts,
        child: SizedBox(
          width: 420.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(t.aria.profileCountsControlDescription),
              const SizedBox(height: 12.0),
              TextField(
                controller: followersController,
                decoration: decoration(t.misskey.followers),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                onChanged: (_) => errorText.value = null,
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: followingController,
                decoration: decoration(t.misskey.following),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                onChanged: (_) => errorText.value = null,
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
              const SizedBox(height: 8.0),
              TextField(
                controller: notesController,
                decoration: decoration(t.misskey.notes),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.done,
                onChanged: (_) => errorText.value = null,
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
              if (errorText.value case final error?) ...[
                const SizedBox(height: 8.0),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    error,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () {
            final request = buildRequest();
            if (request != null) Navigator.of(context).pop(request);
          },
          child: Text(t.misskey.update),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
            backgroundColor: theme.colorScheme.surfaceContainerLowest,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.misskey.cancel),
        ),
      ],
    );
  }
}
