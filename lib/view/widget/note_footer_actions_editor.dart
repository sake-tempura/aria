import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/general_settings.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../util/note_footer_actions.dart';
import '../dialog/confirmation_dialog.dart';

Future<void> showNoteFooterActionsEditor({required BuildContext context}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => const NoteFooterActionsEditor(),
    clipBehavior: Clip.antiAlias,
    isScrollControlled: true,
  );
}

class const NoteFooterActionsEditor({super.key}) extends ConsumerWidget {
  Future<void> _commit(
    WidgetRef ref,
    List<NoteFooterAction> actions, {
    bool resetLegacyVisibility = false,
  }) async {
    await ref
        .read(generalSettingsNotifierProvider.notifier)
        .setNoteFooterActionsWithLegacy(
          actions,
          resetLegacyVisibility: resetLegacyVisibility,
        );
  }

  Future<void> _addAction(
    BuildContext context,
    WidgetRef ref,
    List<NoteFooterAction> actions,
  ) async {
    final missing = NoteFooterAction.values
        .where((action) => !actions.contains(action))
        .toList();
    if (missing.isEmpty) return;
    final result = await showModalBottomSheet<NoteFooterAction>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final action in missing)
            ListTile(
              leading: Icon(noteFooterActionIcon(action)),
              title: Text(noteFooterActionLabel(action)),
              onTap: () => Navigator.of(context).pop(action),
            ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
    );
    if (result != null) {
      await _commit(ref, [...actions, result]);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(generalSettingsNotifierProvider);
    final actions = getConfigurableNoteFooterActions(settings);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t.aria.noteFooterActions,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: t.misskey.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(t.aria.noteFooterActionsDescription),
              ),
            ),
            const SizedBox(height: 8.0),
            Expanded(
              child: ReorderableListView.builder(
                buildDefaultDragHandles: false,
                itemCount: actions.length,
                onReorderItem: (oldIndex, newIndex) {
                  final next = [...actions];
                  final action = next.removeAt(oldIndex);
                  next.insert(newIndex, action);
                  _commit(ref, next);
                },
                itemBuilder: (context, index) {
                  final action = actions[index];
                  final hidden = switch (action) {
                    NoteFooterAction.quote =>
                      !settings.showQuoteButtonInNoteFooter,
                    NoteFooterAction.like =>
                      !settings.showLikeButtonInNoteFooter,
                    NoteFooterAction.clip =>
                      !settings.showClipButtonInNoteFooter,
                    NoteFooterAction.translate =>
                      !settings.showTranslateButtonInNoteFooter,
                    _ => false,
                  };
                  return ListTile(
                    key: ValueKey(action),
                    leading: Icon(noteFooterActionIcon(action)),
                    title: Text(noteFooterActionLabel(action)),
                    subtitle: hidden ? Text(t.misskey.disabled) : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: t.misskey.remove,
                          onPressed: () async {
                            if (action == NoteFooterAction.menu) {
                              final confirmed = await confirm(
                                context,
                                message: t.aria.noteFooterMenuRemoveConfirm,
                              );
                              if (!context.mounted || !confirmed) return;
                            }
                            await _commit(
                              ref,
                              actions.where((item) => item != action).toList(),
                            );
                          },
                          icon: const Icon(Icons.delete_outline),
                        ),
                        ReorderableDragStartListener(
                          index: index,
                          child: const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: Icon(Icons.drag_handle),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: OverflowBar(
                spacing: 8.0,
                children: [
                  TextButton.icon(
                    onPressed: actions.length == NoteFooterAction.values.length
                        ? null
                        : () => _addAction(context, ref, actions),
                    icon: const Icon(Icons.add),
                    label: Text(t.misskey.addItem),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final confirmed = await confirm(
                        context,
                        message: t.misskey.resetAreYouSure,
                      );
                      if (!context.mounted || !confirmed) return;
                      await _commit(
                        ref,
                        normalizeNoteFooterActions(defaultNoteFooterActions),
                        resetLegacyVisibility: true,
                      );
                    },
                    icon: const Icon(Icons.restart_alt),
                    label: Text(t.misskey.default_),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
