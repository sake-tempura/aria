import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../model/id.dart';
import '../../../model/search_notes_filter.dart';
import '../../../provider/api/channel_notifier_provider.dart';
import '../../../provider/api/endpoint_parameters_provider.dart';
import '../../../provider/api/search_notes_notifier_provider.dart';
import '../../../provider/api/user_notifier_provider.dart';
import '../../../provider/id_gen_method_provider.dart';
import '../../../provider/server_url_notifier_provider.dart';
import '../../../util/copy_text.dart';
import '../../../util/pick_date_time.dart';
import '../../../util/punycode.dart';
import '../../dialog/radio_dialog.dart';
import '../../dialog/text_field_dialog.dart';
import '../../dialog/user_select_dialog.dart';
import '../../widget/note_widget.dart';
import '../../widget/paginated_list_view.dart';
import '../../widget/time_widget.dart';
import '../../widget/user_avatar.dart';
import '../../widget/username_widget.dart';
import '../channel/channels_page.dart';

class const SearchNotes({
  super.key,
  required final Account account,
  required final String query,
  final SearchNotesFilter? initialFilter,
  final String? userId,
  final String? channelId,
}) extends HookConsumerWidget {
  String _withWithoutLabel(NotesSearchWithWithoutFilter? value) {
    return switch (value ?? NotesSearchWithWithoutFilter.all) {
      NotesSearchWithWithoutFilter.all => t.aria.filterAll,
      NotesSearchWithWithoutFilter.with_ => t.aria.filterWith,
      NotesSearchWithWithoutFilter.without => t.aria.filterWithout,
    };
  }

  String _visibilityLabel(NotesSearchVisibility? value) {
    return switch (value ?? NotesSearchVisibility.all) {
      NotesSearchVisibility.all => t.aria.filterAll,
      NotesSearchVisibility.public => t.misskey.visibility_.public,
      NotesSearchVisibility.home => t.misskey.visibility_.home,
      NotesSearchVisibility.followers => t.misskey.visibility_.followers,
      NotesSearchVisibility.specified => t.misskey.visibility_.specified,
    };
  }

  Widget _withWithoutTile(
    BuildContext context, {
    required String title,
    required NotesSearchWithWithoutFilter? value,
    required void Function(NotesSearchWithWithoutFilter value) onChanged,
  }) {
    return ListTile(
      title: Text(title),
      subtitle: Text(_withWithoutLabel(value)),
      trailing: const Icon(Icons.navigate_next),
      onTap: () async {
        final result = await showRadioDialog(
          context,
          title: Text(title),
          values: NotesSearchWithWithoutFilter.values,
          initialValue: value ?? NotesSearchWithWithoutFilter.all,
          titleBuilder: (context, value) => Text(_withWithoutLabel(value)),
        );
        if (result != null) onChanged(result);
      },
    );
  }

  String? _normalizeHost(String input) {
    var host = input.trim();
    if (host.isEmpty) return null;
    if (host.startsWith('http://') || host.startsWith('https://')) {
      host = Uri.tryParse(host)?.host ?? host;
    }
    host = host.split('/').first.trim().toLowerCase();
    return host.isEmpty ? null : toAscii(host);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = useState(initialFilter?.userId ?? this.userId);
    final user = userId.value != null
        ? ref.watch(userNotifierProvider(account, userId: userId.value)).value
        : null;
    final channelId = useState(initialFilter?.channelId ?? this.channelId);
    final channel = channelId.value != null
        ? ref.watch(channelNotifierProvider(account, channelId.value!)).value
        : null;
    final localOnly = useState(
      initialFilter?.localOnly ?? this.channelId != null,
    );
    final serverHost = useState<String?>(initialFilter?.serverHost);
    final sinceDate = useState<DateTime?>(initialFilter?.rangeStartAt);
    final untilDate = useState<DateTime?>(initialFilter?.rangeEndAt);
    final visibility = useState<NotesSearchVisibility?>(
      initialFilter?.visibility == NotesSearchVisibility.all
          ? null
          : initialFilter?.visibility,
    );
    final hasFiles = useState<NotesSearchWithWithoutFilter?>(
      initialFilter?.hasFiles == NotesSearchWithWithoutFilter.all
          ? null
          : initialFilter?.hasFiles,
    );
    final hasCw = useState<NotesSearchWithWithoutFilter?>(
      initialFilter?.hasCw == NotesSearchWithWithoutFilter.all
          ? null
          : initialFilter?.hasCw,
    );
    final hasReply = useState<NotesSearchWithWithoutFilter?>(
      initialFilter?.hasReply == NotesSearchWithWithoutFilter.all
          ? null
          : initialFilter?.hasReply,
    );
    final hasPoll = useState<NotesSearchWithWithoutFilter?>(
      initialFilter?.hasPoll == NotesSearchWithWithoutFilter.all
          ? null
          : initialFilter?.hasPoll,
    );
    final searchOperator = useState<NotesSearchOperator?>(
      initialFilter?.searchOperator == NotesSearchOperator.and
          ? null
          : initialFilter?.searchOperator,
    );
    final excludeWords = useState<List<String>?>(
      initialFilter?.excludeWords.isNotEmpty ?? false
          ? initialFilter?.excludeWords
          : null,
    );
    final advancedSyntax = useState(initialFilter?.advancedSyntax ?? false);
    final searchParameters = ref
        .watch(endpointParametersProvider(account, 'notes/search'))
        .value;
    final supportsRangeSearch =
        searchParameters?.any((param) => param.name == 'rangeStartAt') ?? false;
    final idGenMethod = ref.watch(idGenMethodProvider(account)).value;
    final legacySinceId =
        !supportsRangeSearch && idGenMethod != null && sinceDate.value != null
        ? Id(method: idGenMethod, date: sinceDate.value!).toString()
        : null;
    final legacyUntilId =
        !supportsRangeSearch && idGenMethod != null && untilDate.value != null
        ? Id(method: idGenMethod, date: untilDate.value!).toString()
        : null;
    final hasValidFilters =
        query.isNotEmpty ||
        userId.value != null ||
        channelId.value != null ||
        localOnly.value ||
        serverHost.value != null ||
        sinceDate.value != null ||
        untilDate.value != null ||
        (visibility.value ?? NotesSearchVisibility.all) !=
            NotesSearchVisibility.all ||
        (hasFiles.value ?? NotesSearchWithWithoutFilter.all) !=
            NotesSearchWithWithoutFilter.all ||
        (hasCw.value ?? NotesSearchWithWithoutFilter.all) !=
            NotesSearchWithWithoutFilter.all ||
        (hasReply.value ?? NotesSearchWithWithoutFilter.all) !=
            NotesSearchWithWithoutFilter.all ||
        (hasPoll.value ?? NotesSearchWithWithoutFilter.all) !=
            NotesSearchWithWithoutFilter.all ||
        (excludeWords.value?.isNotEmpty ?? false);
    final notes = hasValidFilters
        ? ref.watch(
            searchNotesNotifierProvider(
              account,
              query,
              userId: userId.value,
              channelId: channelId.value,
              localOnly: localOnly.value,
              host:
                  serverHost.value ??
                  (userId.value != null && user != null
                      ? user.host ?? '.'
                      : null),
              sinceId: legacySinceId,
              untilId: legacyUntilId,
              rangeStartAt: supportsRangeSearch ? sinceDate.value : null,
              rangeEndAt: supportsRangeSearch ? untilDate.value : null,
              visibility: visibility.value,
              hasFiles: hasFiles.value,
              hasCw: hasCw.value,
              hasReply: hasReply.value,
              hasPoll: hasPoll.value,
              searchOperator: searchOperator.value,
              excludeWords: excludeWords.value,
              advancedSyntax: advancedSyntax.value ? true : null,
            ),
          )
        : null;
    final host = useMemoized(
      () => switch (user?.host) {
        final host? => toUnicode(host),
        _ => null,
      },
      [user?.host],
    );
    final theme = Theme.of(context);
    final style = DefaultTextStyle.of(context).style;
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));

    return PaginatedListView(
      header: SliverList.list(
        children: [
          const SizedBox(height: 8.0),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8.0),
              width: maxContentWidth,
              child: ExpansionTile(
                leading: Stack(
                  children: [
                    const Icon(Icons.tune),
                    if (userId.value != null ||
                        channelId.value != null ||
                        localOnly.value ||
                        sinceDate.value != null ||
                        untilDate.value != null)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.colorScheme.primary,
                        ),
                        child: const SizedBox(height: 12.0, width: 12.0),
                      ),
                  ],
                ),
                title: Text(t.misskey.options),
                initiallyExpanded:
                    this.userId != null || this.channelId != null,
                backgroundColor: theme.colorScheme.surface,
                collapsedBackgroundColor: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
                collapsedShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
                children: [
                  const Divider(height: 1.0),
                  SwitchListTile(
                    title: Text(t.misskey.localOnly),
                    value: localOnly.value,
                    onChanged: channelId.value == null
                        ? (value) {
                            localOnly.value = value;
                            if (value) serverHost.value = null;
                          }
                        : null,
                  ),
                  ListTile(
                    title: Text(t.aria.server),
                    subtitle: Text(serverHost.value ?? t.misskey.notSet),
                    trailing: serverHost.value != null
                        ? IconButton(
                            onPressed: () => serverHost.value = null,
                            icon: const Icon(Icons.close),
                          )
                        : const Icon(Icons.navigate_next),
                    onTap: () async {
                      final result = await showTextFieldDialog(
                        context,
                        title: Text(t.aria.server),
                        initialText: serverHost.value ?? '',
                      );
                      if (result != null) {
                        serverHost.value = _normalizeHost(result);
                        if (serverHost.value != null) {
                          localOnly.value = false;
                        }
                      }
                    },
                  ),
                  ListTile(
                    title: Text(t.misskey.user),
                    subtitle: user != null
                        ? UsernameWidget(
                            account: account,
                            leadingSpans: [
                              WidgetSpan(
                                child: UserAvatar(account: account, user: user),
                              ),
                              const TextSpan(text: ' '),
                            ],
                            user: user,
                            trailingSpans: [
                              const TextSpan(text: ' '),
                              TextSpan(text: '@${user.username}'),
                              if (user.host != null)
                                TextSpan(
                                  text: '@$host',
                                  style: TextStyle(
                                    color: style.color?.withValues(alpha: 0.5),
                                  ),
                                ),
                            ],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          )
                        : Text(t.misskey.notSet),
                    trailing: userId.value != null
                        ? IconButton(
                            onPressed: () => userId.value = null,
                            icon: const Icon(Icons.close),
                          )
                        : const Icon(Icons.navigate_next),
                    onTap: () async {
                      final result = await selectUser(
                        context,
                        account,
                        includeSelf: true,
                        localOnly: localOnly.value,
                      );
                      if (result != null) {
                        userId.value = result.id;
                      }
                    },
                  ),
                  ListTile(
                    title: Text(t.misskey.channel),
                    subtitle: Text(channel?.name ?? t.misskey.notSet),
                    trailing: channelId.value != null
                        ? IconButton(
                            onPressed: () => channelId.value = null,
                            icon: const Icon(Icons.close),
                          )
                        : const Icon(Icons.navigate_next),
                    onTap: () async {
                      final result = await showDialog<CommunityChannel>(
                        context: context,
                        builder: (context) => ChannelsPage(
                          account: account,
                          onChannelTap: (channel) => context.pop(channel),
                          initialIndex: account.isGuest ? 1 : 2,
                        ),
                      );
                      if (result != null) {
                        channelId.value = result.id;
                        localOnly.value = true;
                      }
                    },
                  ),
                  ListTile(
                    title: Text(t.aria.sinceDate),
                    subtitle: TimeWidget(
                      time: sinceDate.value,
                      absolute: true,
                      fallbackText: t.misskey.notSet,
                      disableTooltip: true,
                    ),
                    trailing: sinceDate.value != null
                        ? IconButton(
                            onPressed: () => sinceDate.value = null,
                            icon: const Icon(Icons.close),
                          )
                        : const Icon(Icons.navigate_next),
                    onTap: () async {
                      final result = await pickDateTime(
                        context,
                        initialDate: sinceDate.value,
                      );
                      if (result != null) {
                        sinceDate.value = result;
                      }
                    },
                  ),
                  ListTile(
                    title: Text(t.aria.untilDate),
                    subtitle: TimeWidget(
                      time: untilDate.value,
                      absolute: true,
                      fallbackText: t.misskey.notSet,
                      disableTooltip: true,
                    ),
                    trailing: untilDate.value != null
                        ? IconButton(
                            onPressed: () => untilDate.value = null,
                            icon: const Icon(Icons.close),
                          )
                        : const Icon(Icons.navigate_next),
                    onTap: () async {
                      final result = await pickDateTime(
                        context,
                        initialDate: untilDate.value,
                      );
                      if (result != null) {
                        untilDate.value = result;
                      }
                    },
                  ),
                  if (ref
                          .watch(
                            endpointParametersProvider(account, 'notes/search'),
                          )
                          .value
                          ?.any((param) => param.name == 'advancedSyntax') ??
                      false) ...[
                    const Divider(height: 1.0),
                    SwitchListTile(
                      title: Text(t.aria.advancedSearchSyntax),
                      value: advancedSyntax.value,
                      onChanged: (value) => advancedSyntax.value = value,
                    ),
                    ListTile(
                      title: Text(t.aria.searchVisibility),
                      subtitle: Text(_visibilityLabel(visibility.value)),
                      trailing: const Icon(Icons.navigate_next),
                      onTap: () async {
                        final result = await showRadioDialog(
                          context,
                          title: Text(t.aria.searchVisibility),
                          values: NotesSearchVisibility.values,
                          initialValue:
                              visibility.value ?? NotesSearchVisibility.all,
                          titleBuilder: (context, value) =>
                              Text(_visibilityLabel(value)),
                        );
                        if (result != null) visibility.value = result;
                      },
                    ),
                    ListTile(
                      title: Text(t.aria.searchOperator),
                      subtitle: Text(
                        (searchOperator.value ?? NotesSearchOperator.and).name
                            .toUpperCase(),
                      ),
                      trailing: const Icon(Icons.navigate_next),
                      onTap: () async {
                        final result = await showRadioDialog(
                          context,
                          title: Text(t.aria.searchOperator),
                          values: NotesSearchOperator.values,
                          initialValue:
                              searchOperator.value ?? NotesSearchOperator.and,
                          titleBuilder: (context, value) =>
                              Text(value.name.toUpperCase()),
                        );
                        if (result != null) searchOperator.value = result;
                      },
                    ),
                    ListTile(
                      title: Text(t.aria.excludeWords),
                      subtitle: Text(
                        excludeWords.value?.isNotEmpty ?? false
                            ? excludeWords.value!.join(', ')
                            : t.misskey.notSet,
                      ),
                      trailing: const Icon(Icons.navigate_next),
                      onTap: () async {
                        final result = await showTextFieldDialog(
                          context,
                          title: Text(t.aria.excludeWords),
                          initialText: excludeWords.value?.join(' ') ?? '',
                        );
                        if (result != null) {
                          final words = result
                              .split(RegExp(r'\s+'))
                              .map((word) => word.trim())
                              .where((word) => word.isNotEmpty)
                              .toList();
                          excludeWords.value = words.isEmpty ? null : words;
                        }
                      },
                    ),
                    _withWithoutTile(
                      context,
                      title: t.aria.searchHasFiles,
                      value: hasFiles.value,
                      onChanged: (value) => hasFiles.value = value,
                    ),
                    _withWithoutTile(
                      context,
                      title: t.aria.searchHasCw,
                      value: hasCw.value,
                      onChanged: (value) => hasCw.value = value,
                    ),
                    _withWithoutTile(
                      context,
                      title: t.aria.searchHasReply,
                      value: hasReply.value,
                      onChanged: (value) => hasReply.value = value,
                    ),
                    _withWithoutTile(
                      context,
                      title: t.aria.searchHasPoll,
                      value: hasPoll.value,
                      onChanged: (value) => hasPoll.value = value,
                    ),
                  ],
                  const Divider(height: 1.0),
                  ListTile(
                    leading: const Icon(Icons.link),
                    title: Text(t.aria.copySearchUrl),
                    onTap: () {
                      final filter = SearchNotesFilter(
                        query: query,
                        userId: userId.value,
                        userHost: user?.host,
                        channelId: channelId.value,
                        localOnly: localOnly.value,
                        serverHost: serverHost.value,
                        rangeStartAt: sinceDate.value,
                        rangeEndAt: untilDate.value,
                        visibility:
                            visibility.value ?? NotesSearchVisibility.all,
                        hasFiles:
                            hasFiles.value ?? NotesSearchWithWithoutFilter.all,
                        hasCw: hasCw.value ?? NotesSearchWithWithoutFilter.all,
                        hasReply:
                            hasReply.value ?? NotesSearchWithWithoutFilter.all,
                        hasPoll:
                            hasPoll.value ?? NotesSearchWithWithoutFilter.all,
                        searchOperator:
                            searchOperator.value ?? NotesSearchOperator.and,
                        excludeWords: excludeWords.value ?? [],
                        advancedSyntax: advancedSyntax.value,
                      );
                      copyToClipboard(
                        context,
                        serverUrl
                            .replace(
                              pathSegments: ['search'],
                              queryParameters: filter.toQueryParameters(),
                            )
                            .toString(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      paginationState: notes,
      itemBuilder: (context, note) =>
          NoteWidget(account: account, noteId: note.id),
      onRefresh: () => ref.refresh(
        searchNotesNotifierProvider(
          account,
          query,
          userId: userId.value,
          channelId: channelId.value,
          localOnly: localOnly.value,
          host:
              serverHost.value ??
              (userId.value != null && user != null ? user.host ?? '.' : null),
          sinceId: legacySinceId,
          untilId: legacyUntilId,
          rangeStartAt: supportsRangeSearch ? sinceDate.value : null,
          rangeEndAt: supportsRangeSearch ? untilDate.value : null,
          visibility: visibility.value,
          hasFiles: hasFiles.value,
          hasCw: hasCw.value,
          hasReply: hasReply.value,
          hasPoll: hasPoll.value,
          searchOperator: searchOperator.value,
          excludeWords: excludeWords.value,
          advancedSyntax: advancedSyntax.value ? true : null,
        ).future,
      ),
      loadMore: (skipError) => ref
          .read(
            searchNotesNotifierProvider(
              account,
              query,
              userId: userId.value,
              channelId: channelId.value,
              localOnly: localOnly.value,
              host:
                  serverHost.value ??
                  (userId.value != null && user != null
                      ? user.host ?? '.'
                      : null),
              sinceId: legacySinceId,
              untilId: legacyUntilId,
              rangeStartAt: supportsRangeSearch ? sinceDate.value : null,
              rangeEndAt: supportsRangeSearch ? untilDate.value : null,
              visibility: visibility.value,
              hasFiles: hasFiles.value,
              hasCw: hasCw.value,
              hasReply: hasReply.value,
              hasPoll: hasPoll.value,
              searchOperator: searchOperator.value,
              excludeWords: excludeWords.value,
              advancedSyntax: advancedSyntax.value ? true : null,
            ).notifier,
          )
          .loadMore(skipError: skipError),
      noItemsLabel: t.misskey.noNotes,
    );
  }
}
