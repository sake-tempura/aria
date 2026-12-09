import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/general_settings.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../util/post_form_actions.dart';
import '../dialog/confirmation_dialog.dart';

Future<void> showPostFormActionsEditor({required BuildContext context}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => const PostFormActionsEditor(),
    clipBehavior: Clip.antiAlias,
    isScrollControlled: true,
  );
}

class const PostFormActionsEditor({super.key}) extends ConsumerWidget {
  Future<void> _commit(WidgetRef ref, List<PostFormAction> actions) async {
    await ref
        .read(generalSettingsNotifierProvider.notifier)
        .setPostFormActions(actions);
  }

  Future<void> _addAction(
    BuildContext context,
    WidgetRef ref,
    List<PostFormAction> actions,
  ) async {
    final missing = PostFormAction.values
        .where((action) => !actions.contains(action))
        .toList();
    if (missing.isEmpty) return;
    final result = await showModalBottomSheet<PostFormAction>(
      context: context,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final action in missing)
            ListTile(
              leading: Icon(postFormActionIcon(action)),
              title: Text(postFormActionLabel(action)),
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
    final actions = normalizePostFormActions(settings.postFormActions);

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
                      t.aria.postFormActions,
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
                child: Text(t.aria.postFormActionsDescription),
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
                  return ListTile(
                    key: ValueKey(action),
                    leading: Icon(postFormActionIcon(action)),
                    title: Text(postFormActionLabel(action)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: t.misskey.remove,
                          onPressed: () async {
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
                    onPressed: actions.length == PostFormAction.values.length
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
                        normalizePostFormActions(defaultPostFormActions),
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
