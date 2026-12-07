import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/note_quotes_notifier_provider.dart';
import '../widget/note_widget.dart';
import '../widget/paginated_list_view.dart';

class const NoteQuotesPage({
  super.key,
  required final Account account,
  required final String noteId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(noteQuotesNotifierProvider(account, noteId));

    return Scaffold(
      appBar: AppBar(title: Text(t.misskey.quote)),
      body: PaginatedListView(
        paginationState: notes,
        itemBuilder: (context, note) =>
            NoteWidget(account: account, noteId: note.id),
        onRefresh: () =>
            ref.refresh(noteQuotesNotifierProvider(account, noteId).future),
        loadMore: (skipError) => ref
            .read(noteQuotesNotifierProvider(account, noteId).notifier)
            .loadMore(skipError: skipError),
        noItemsLabel: t.misskey.noNotes,
      ),
    );
  }
}
