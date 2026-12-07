import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/pick_date_time.dart';
import '../../widget/account_settings_scaffold.dart';
import '../../widget/time_widget.dart';

class const MakePrivateManyPage({super.key, required final Account account})
    extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sinceDate = useState<DateTime?>(null);
    final untilDate = useState<DateTime?>(null);
    final preview = useState<NotesMakePrivateManyPreviewResponse?>(null);
    final confirmationController = useTextEditingController();
    final confirmationText = useValueListenable(confirmationController).text;
    final canPreview = sinceDate.value != null && untilDate.value != null;

    Future<void> fetchPreview() async {
      preview.value = null;
      confirmationController.clear();
      final requestSinceDate = sinceDate.value!;
      final requestUntilDate = untilDate.value!;
      final result = await futureWithDialog(
        context,
        ref
            .read(misskeyProvider(account))
            .notes
            .makePrivateManyPreview(
              NotesMakePrivateManyPreviewRequest(
                sinceDate: requestSinceDate,
                untilDate: requestUntilDate,
              ),
            ),
      );
      if (result != null &&
          sinceDate.value == requestSinceDate &&
          untilDate.value == requestUntilDate) {
        preview.value = result;
      }
    }

    Widget notePreview(Note note) {
      return ListTile(
        dense: true,
        title: Text(
          note.text ?? note.cw ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: TimeWidget(time: note.createdAt),
      );
    }

    final count = preview.value?.count ?? 0;

    return AccountSettingsScaffold(
      account: account,
      appBar: AppBar(title: Text(t.aria.makePrivateMany)),
      body: ListView(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.all(8.0),
              width: maxContentWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    leading: const Icon(Icons.play_arrow),
                    title: Text(t.aria.sinceDate),
                    subtitle: TimeWidget(
                      time: sinceDate.value,
                      fallbackText: t.misskey.notSet,
                    ),
                    onTap: () async {
                      final result = await pickDateTime(
                        context,
                        initialDate: sinceDate.value,
                      );
                      if (result != null) {
                        sinceDate.value = result;
                        preview.value = null;
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.stop),
                    title: Text(t.aria.untilDate),
                    subtitle: TimeWidget(
                      time: untilDate.value,
                      fallbackText: t.misskey.notSet,
                    ),
                    onTap: () async {
                      final result = await pickDateTime(
                        context,
                        initialDate: untilDate.value,
                      );
                      if (result != null) {
                        untilDate.value = result;
                        preview.value = null;
                      }
                    },
                  ),
                  const SizedBox(height: 8.0),
                  FilledButton.tonalIcon(
                    onPressed: canPreview ? fetchPreview : null,
                    icon: const Icon(Icons.visibility),
                    label: Text(t.aria.previewTargetNotes),
                  ),
                  if (preview.value case final value?) ...[
                    const SizedBox(height: 12.0),
                    Text(
                      t.aria.makePrivateManyCount(count: value.count),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (value.newest.isNotEmpty) ...[
                      const SizedBox(height: 8.0),
                      Text(t.aria.newestTargetNotes),
                      ...value.newest.map(notePreview),
                    ],
                    if (value.oldest.isNotEmpty) ...[
                      const SizedBox(height: 8.0),
                      Text(t.aria.oldestTargetNotes),
                      ...value.oldest.map(notePreview),
                    ],
                    const SizedBox(height: 12.0),
                    Text(t.aria.makePrivateManyWarning),
                    const SizedBox(height: 8.0),
                    TextField(
                      controller: confirmationController,
                      decoration: InputDecoration(
                        labelText: t.aria.typeCountToConfirm(count: count),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8.0),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed:
                          count > 0 && confirmationText.trim() == '$count'
                          ? () async {
                              final result = await futureWithDialog(
                                context,
                                ref
                                    .read(misskeyProvider(account))
                                    .notes
                                    .makePrivateMany(
                                      NotesMakePrivateManyRequest(
                                        sinceDate: sinceDate.value!,
                                        untilDate: untilDate.value!,
                                      ),
                                    )
                                    .then((_) => true),
                              );
                              if (!context.mounted) return;
                              if (result ?? false) context.pop();
                            }
                          : null,
                      icon: const Icon(Icons.lock),
                      label: Text(t.aria.makePrivateManyExecute),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
