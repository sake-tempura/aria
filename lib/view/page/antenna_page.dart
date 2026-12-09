import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/max_content_width.dart';
import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/antenna_settings.dart';
import '../../model/tab_settings.dart';
import '../../provider/api/antenna_notes_search_notifier_provider.dart';
import '../../provider/api/antennas_notifier_provider.dart';
import '../../provider/api/endpoints_notifier_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../provider/tempura_capabilities_provider.dart';
import '../../util/copy_text.dart';
import '../../util/future_with_dialog.dart';
import '../../util/launch_url.dart';
import '../dialog/antenna_match_info_dialog.dart';
import '../dialog/antenna_settings_dialog.dart';
import '../dialog/confirmation_dialog.dart';
import '../widget/note_widget.dart';
import '../widget/paginated_list_view.dart';
import '../widget/timeline_list_view.dart';

class const AntennaPage({
  super.key,
  required final Account account,
  required final String antennaId,
}) extends HookConsumerWidget {
  Future<void> _edit(WidgetRef ref, Antenna antenna) async {
    final result = await showDialog<AntennaSettings>(
      context: ref.context,
      builder: (context) => AntennaSettingsDialog(
        account: account,
        settings: AntennaSettings.fromAntenna(antenna),
      ),
    );
    if (!ref.context.mounted) return;
    if (result != null) {
      await futureWithDialog(
        ref.context,
        ref
            .read(antennasNotifierProvider(account).notifier)
            .updateAntenna(
              antenna,
              name: result.name,
              src: result.src,
              userListId: result.userListId,
              keywords: result.keywords,
              excludeKeywords: result.excludeKeywords,
              mustExcludeKeywords: result.mustExcludeKeywords,
              expression: result.expression,
              expressionIsExplicit: true,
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
  }

  Future<void> _duplicate(WidgetRef ref, Antenna antenna) async {
    final suffix = ' - ${t.aria.antennaCopySuffix}';
    final name =
        antenna.name.substring(
          0,
          min(antenna.name.length, max(0, 100 - suffix.length)),
        ) +
        suffix;
    final result = await showDialog<AntennaSettings>(
      context: ref.context,
      builder: (context) => AntennaSettingsDialog(
        account: account,
        settings: AntennaSettings.fromAntenna(antenna).copyWith(name: name),
      ),
    );
    if (!ref.context.mounted) return;
    if (result != null) {
      await futureWithDialog(
        ref.context,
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
              notify: result.notify,
              localOnly: result.localOnly,
              excludeBots: result.excludeBots,
              excludeNotesInSensitiveChannel:
                  result.excludeNotesInSensitiveChannel,
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final antenna = ref
        .watch(antennasNotifierProvider(account))
        .value
        ?.firstWhereOrNull((antenna) => antenna.id == antennaId);
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));
    final url = serverUrl.replace(pathSegments: ['my', 'antennas', antennaId]);
    final canSearch = ref.watch(
      tempuraCapabilitiesProvider(account)
          .select((value) => value.value?.antennaTimelineSearch ?? false),
    );
    final searchController = useTextEditingController();
    final searchInput = useState('');
    final debouncedQuery =
        useDebounced(
          searchInput.value.trim(),
          const Duration(milliseconds: 500),
        ) ??
        '';
    final tabSettings = TabSettings.antenna(account, antennaId);

    return Scaffold(
      appBar: AppBar(
        title: Text(antenna?.name ?? ''),
        actions: [
          PopupMenuButton<void>(
            itemBuilder: (context) => [
              PopupMenuItem(
                onTap: () => launchUrl(ref, url),
                child: Text(t.aria.openInBrowser),
              ),
              PopupMenuItem(
                onTap: () => copyToClipboard(context, url.toString()),
                child: Text(t.misskey.copyLink),
              ),
              if ((ref
                          .watch(endpointsNotifierProvider(account.host))
                          .value
                          ?.contains('antennas/match-info') ??
                      false) &&
                  antenna != null)
                PopupMenuItem(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => AntennaMatchInfoDialog(
                      account: account,
                      antennaId: antennaId,
                    ),
                  ),
                  child: Text(t.aria.antennaMatchInfo),
                ),
              if (antenna != null)
                PopupMenuItem(
                  onTap: () => _duplicate(ref, antenna),
                  child: Text(t.misskey.duplicate),
                ),
              if (antenna != null)
                PopupMenuItem(
                  onTap: () => _edit(ref, antenna),
                  child: Text(t.misskey.editAntenna),
                ),
              PopupMenuItem(
                onTap: () async {
                  final confirmed = await confirm(
                    context,
                    message: t.misskey.deleteAreYouSure(x: antenna?.name ?? ''),
                  );
                  if (!context.mounted) return;
                  if (confirmed) {
                    await futureWithDialog(
                      context,
                      ref
                          .read(antennasNotifierProvider(account).notifier)
                          .delete(antennaId),
                    );
                    if (!context.mounted) return;
                    context.pop();
                  }
                },
                child: Text(
                  t.misskey.delete,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (canSearch)
            Center(
              child: Container(
                margin: const EdgeInsets.all(8.0),
                width: maxContentWidth,
                child: Shortcuts(
                  shortcuts: disablingTextShortcuts,
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: t.aria.searchThisAntenna,
                      counterText: '',
                      suffixIcon: searchInput.value.isNotEmpty
                          ? IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .clearButtonTooltip,
                              onPressed: () {
                                searchController.clear();
                                searchInput.value = '';
                              },
                              icon: const Icon(Icons.close),
                            )
                          : null,
                    ),
                    maxLength: 100,
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => searchInput.value = value,
                    onTapOutside: (_) => primaryFocus?.unfocus(),
                  ),
                ),
              ),
            ),
          Expanded(
            child: searchInput.value.trim().isEmpty
                ? TimelineListView(tabSettings: tabSettings)
                : debouncedQuery.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _AntennaSearchResults(
                    account: account,
                    antennaId: antennaId,
                    query: debouncedQuery,
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: t.misskey.editAntenna,
        onPressed: antenna != null ? () => _edit(ref, antenna) : null,
        child: const Icon(Icons.edit),
      ),
    );
  }
}

class const _AntennaSearchResults({
  required final Account account,
  required final String antennaId,
  required final String query,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(
      antennaNotesSearchNotifierProvider(account, antennaId, query),
    );

    return PaginatedListView(
      paginationState: notes,
      itemBuilder: (context, note) =>
          NoteWidget(account: account, noteId: note.id, antennaId: antennaId),
      onRefresh: () => ref.refresh(
        antennaNotesSearchNotifierProvider(account, antennaId, query).future,
      ),
      loadMore: (skipError) => ref
          .read(
            antennaNotesSearchNotifierProvider(
              account,
              antennaId,
              query,
            ).notifier,
          )
          .loadMore(skipError: skipError),
      noItemsLabel: t.misskey.noNotes,
    );
  }
}
