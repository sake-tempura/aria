import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/future_with_dialog.dart';

class const AntennaMatchInfoDialog({
  super.key,
  required final Account account,
  required final String antennaId,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final removedNoteIds = useState(<String>{});
    final data = useFuture(
      useMemoized(() async {
        final misskey = ref.read(misskeyProvider(account));
        final notes = (await misskey.antennas.notes(
          AntennasNotesRequest(antennaId: antennaId, limit: 20),
        )).toList();
        final matchInfo = notes.isEmpty
            ? const <AntennasMatchInfoResponse>[]
            : (await misskey.antennas.matchInfo(
                AntennasMatchInfoRequest(
                  antennaId: antennaId,
                  noteIds: notes.map((note) => note.id).toList(),
                ),
              )).toList();
        return (notes, matchInfo);
      }, []),
    );

    return AlertDialog(
      title: Text(t.aria.antennaMatchInfo),
      content: SizedBox(
        width: 600.0,
        height: 500.0,
        child: switch (data) {
          AsyncSnapshot(hasData: true, :final data?) =>
            data.$1.isEmpty
                ? Center(child: Text(t.misskey.noNotes))
                : ListView.builder(
                    itemCount: data.$1.length,
                    itemBuilder: (context, index) {
                      final note = data.$1[index];
                      final info = data.$2
                          .where((info) => info.noteId == note.id)
                          .firstOrNull;
                      final removed = removedNoteIds.value.contains(note.id);
                      return Card(
                        child: ListTile(
                          title: Text(
                            note.text ?? note.cw ?? '',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: info != null
                              ? Text(
                                  [
                                    if (info.matchedKeywords.isNotEmpty)
                                      '${t.aria.matchedKeywords}: ${info.matchedKeywords.map((group) => group.join(' ')).join(' / ')}',
                                    if (info.matchedExcludeKeywords.isNotEmpty)
                                      '${t.aria.matchedExcludeKeywords}: ${info.matchedExcludeKeywords.map((group) => group.join(' ')).join(' / ')}',
                                  ].join('\n'),
                                )
                              : null,
                          trailing: IconButton(
                            tooltip: t.aria.removeFromAntenna,
                            onPressed: removed
                                ? null
                                : () async {
                                    final result = await futureWithDialog(
                                      context,
                                      ref
                                          .read(misskeyProvider(account))
                                          .antennas
                                          .removeNote(
                                            AntennasRemoveNoteRequest(
                                              antennaId: antennaId,
                                              noteId: note.id,
                                            ),
                                          )
                                          .then((_) => true),
                                    );
                                    if (result ?? false) {
                                      removedNoteIds.value = {
                                        ...removedNoteIds.value,
                                        note.id,
                                      };
                                    }
                                  },
                            icon: Icon(
                              removed ? Icons.check : Icons.remove_circle,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          AsyncSnapshot(hasError: true, :final error?) => Center(
            child: Text('$error'),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}
