import 'package:collection/collection.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/lists_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/future_with_dialog.dart';
import '../dialog/radio_dialog.dart';
import '../dialog/text_field_dialog.dart';
import '../dialog/user_select_dialog.dart';

class const CustomTimelineSettingsEditor({
  super.key,
  required final Account account,
  required final NotesCustomTimelineRequest request,
  required final void Function(NotesCustomTimelineRequest request) onChanged,
  final bool? withSensitive,
  final void Function(bool value)? onWithSensitiveChanged,
}) extends HookConsumerWidget {
  Future<Set<String>?> _selectIds<T>({
    required BuildContext context,
    required String title,
    required Future<Iterable<T>> itemsFuture,
    required Set<String> initialIds,
    required String Function(T item) idOf,
    required String Function(T item) titleOf,
    String Function(T item)? subtitleOf,
  }) async {
    final items = await futureWithDialog(context, itemsFuture);
    if (!context.mounted || items == null) return null;
    final selected = initialIds.toSet();
    return await showDialog<Set<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final item in items)
                  CheckboxListTile(
                    value: selected.contains(idOf(item)),
                    title: Text(titleOf(item)),
                    subtitle: subtitleOf != null
                        ? Text(subtitleOf(item))
                        : null,
                    onChanged: (value) => setState(() {
                      if (value ?? false) {
                        selected.add(idOf(item));
                      } else {
                        selected.remove(idOf(item));
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => context.pop(),
              child: Text(t.misskey.cancel),
            ),
            TextButton(
              onPressed: () => context.pop(selected),
              child: Text(t.misskey.done),
            ),
          ],
        ),
      ),
    );
  }

  List<String> _splitKeywords(String input) {
    return input
        .split(RegExp(r'[\n,]'))
        .map((keyword) => keyword.trim())
        .where((keyword) => keyword.isNotEmpty)
        .toList();
  }

  Future<void> _editKeywords(
    BuildContext context, {
    required String title,
    required List<String> initialValue,
    required void Function(List<String> keywords) update,
  }) async {
    final result = await showTextFieldDialog(
      context,
      title: Text(title),
      initialText: initialValue.join('\n'),
      minLines: 3,
      maxLines: null,
      maxLength: 1000,
    );
    if (result != null) {
      update(_splitKeywords(result));
    }
  }

  String _triStateLabel(CustomTimelineFilter? value) {
    return switch (value ?? CustomTimelineFilter.all) {
      CustomTimelineFilter.all => t.aria.filterAll,
      CustomTimelineFilter.exclude => t.aria.filterExclude,
      CustomTimelineFilter.only => t.aria.filterOnly,
    };
  }

  String _replyLabel(CustomTimelineReplyFilter? value) {
    return switch (value ?? CustomTimelineReplyFilter.include) {
      CustomTimelineReplyFilter.include => t.aria.filterInclude,
      CustomTimelineReplyFilter.exclude => t.aria.filterExclude,
      CustomTimelineReplyFilter.only => t.aria.filterOnly,
    };
  }

  String _visibilityLabel(CustomTimelineVisibilityFilter? value) {
    return switch (value ?? CustomTimelineVisibilityFilter.all) {
      CustomTimelineVisibilityFilter.all => t.aria.filterAll,
      CustomTimelineVisibilityFilter.public => t.misskey.visibility_.public,
      CustomTimelineVisibilityFilter.publicNonLtl => t.aria.publicNonLtl,
      CustomTimelineVisibilityFilter.home => t.misskey.visibility_.home,
      CustomTimelineVisibilityFilter.followers =>
        t.misskey.visibility_.followers,
      CustomTimelineVisibilityFilter.specified =>
        t.misskey.visibility_.specified,
    };
  }

  Widget _filterTile<Filter>({
    required BuildContext context,
    required String title,
    required String valueLabel,
    required List<Filter> values,
    required Filter initialValue,
    required String Function(Filter value) labelOf,
    required void Function(Filter value) update,
  }) {
    return ListTile(
      title: Text(title),
      subtitle: Text(valueLabel),
      trailing: const Icon(Icons.navigate_next),
      onTap: () async {
        final result = await showRadioDialog<Filter>(
          context,
          title: Text(title),
          values: values,
          initialValue: initialValue,
          titleBuilder: (context, value) => Text(labelOf(value)),
        );
        if (result != null) {
          update(result);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(listsNotifierProvider(account)).value ?? [];
    final sensitive = withSensitive;
    final onSensitiveChanged = onWithSensitiveChanged;
    void update(NotesCustomTimelineRequest request) => onChanged(request);

    return Column(
      children: [
        SwitchListTile(
          title: Text(t.misskey.timelines_.home),
          value: request.useHome,
          onChanged: (value) => update(request.copyWith(useHome: value)),
        ),
        SwitchListTile(
          title: Text(t.misskey.timelines_.local),
          value: request.useLocal,
          onChanged: (value) => update(request.copyWith(useLocal: value)),
        ),
        SwitchListTile(
          title: Text(t.misskey.timelines_.social),
          value: request.useSocial,
          onChanged: (value) => update(request.copyWith(useSocial: value)),
        ),
        SwitchListTile(
          title: Text(t.misskey.timelines_.global),
          value: request.useGlobal,
          onChanged: (value) => update(request.copyWith(useGlobal: value)),
        ),
        ListTile(
          title: Text(t.misskey.userList),
          subtitle: Text(
            request.listIds
                .map(
                  (id) =>
                      lists.firstWhereOrNull((list) => list.id == id)?.name ??
                      id,
                )
                .join(', '),
          ),
          trailing: const Icon(Icons.navigate_next),
          onTap: () async {
            final result = await _selectIds<UsersList>(
              context: context,
              title: t.misskey.userList,
              itemsFuture: ref.read(listsNotifierProvider(account).future),
              initialIds: request.listIds.toSet(),
              idOf: (list) => list.id,
              titleOf: (list) => list.name ?? list.id,
            );
            if (result != null) {
              update(request.copyWith(listIds: result.toList()));
            }
          },
        ),
        ListTile(
          title: Text(t.aria.relays),
          subtitle: Text(
            request.relayIds.isEmpty
                ? t.misskey.notSet
                : request.relayIds.join(', '),
          ),
          trailing: const Icon(Icons.navigate_next),
          onTap: () async {
            final result = await _selectIds<RelaysListResponse>(
              context: context,
              title: t.aria.relays,
              itemsFuture: ref.read(misskeyProvider(account)).relays.list(),
              initialIds: request.relayIds.toSet(),
              idOf: (relay) => relay.id,
              titleOf: (relay) => relay.inbox,
              subtitleOf: (relay) => relay.status,
            );
            if (result != null) {
              update(request.copyWith(relayIds: result.toList()));
            }
          },
        ),
        ListTile(
          title: Text(t.aria.usersToShow),
          subtitle: Text(
            request.userIds.isEmpty
                ? t.misskey.notSet
                : request.userIds.join(', '),
          ),
          trailing: request.userIds.isEmpty
              ? const Icon(Icons.navigate_next)
              : IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => update(request.copyWith(userIds: [])),
                ),
          onTap: () async {
            final user = await selectUser(context, account, includeSelf: true);
            if (user != null) {
              update(
                request.copyWith(
                  userIds: {...request.userIds, user.id}.toList(),
                ),
              );
            }
          },
        ),
        ListTile(
          title: Text(t.aria.includeKeywords),
          subtitle: Text(
            request.includeKeywords.isEmpty
                ? t.misskey.notSet
                : request.includeKeywords.join(', '),
          ),
          trailing: const Icon(Icons.navigate_next),
          onTap: () => _editKeywords(
            context,
            title: t.aria.includeKeywords,
            initialValue: request.includeKeywords,
            update: (keywords) =>
                update(request.copyWith(includeKeywords: keywords)),
          ),
        ),
        ListTile(
          title: Text(t.aria.excludeKeywords),
          subtitle: Text(
            request.excludeKeywords.isEmpty
                ? t.misskey.notSet
                : request.excludeKeywords.join(', '),
          ),
          trailing: const Icon(Icons.navigate_next),
          onTap: () => _editKeywords(
            context,
            title: t.aria.excludeKeywords,
            initialValue: request.excludeKeywords,
            update: (keywords) =>
                update(request.copyWith(excludeKeywords: keywords)),
          ),
        ),
        _filterTile<CustomTimelineFilter>(
          context: context,
          title: t.aria.renoteFilter,
          valueLabel: _triStateLabel(request.renoteFilter),
          values: CustomTimelineFilter.values,
          initialValue: request.renoteFilter ?? CustomTimelineFilter.all,
          labelOf: (value) => _triStateLabel(value),
          update: (value) => update(request.copyWith(renoteFilter: value)),
        ),
        _filterTile<CustomTimelineReplyFilter>(
          context: context,
          title: t.aria.replyFilter,
          valueLabel: _replyLabel(request.replyFilter),
          values: CustomTimelineReplyFilter.values,
          initialValue:
              request.replyFilter ?? CustomTimelineReplyFilter.include,
          labelOf: (value) => _replyLabel(value),
          update: (value) => update(request.copyWith(replyFilter: value)),
        ),
        for (final (title, current, updateFilter) in [
          (
            t.aria.fileFilter,
            request.fileFilter,
            (CustomTimelineFilter value) =>
                update(request.copyWith(fileFilter: value)),
          ),
          (
            t.aria.localOnlyFilter,
            request.localOnlyFilter,
            (CustomTimelineFilter value) =>
                update(request.copyWith(localOnlyFilter: value)),
          ),
          (
            t.aria.cwFilter,
            request.cwFilter,
            (CustomTimelineFilter value) =>
                update(request.copyWith(cwFilter: value)),
          ),
          (
            t.aria.pollFilter,
            request.pollFilter,
            (CustomTimelineFilter value) =>
                update(request.copyWith(pollFilter: value)),
          ),
          (
            t.aria.quoteFilter,
            request.quoteFilter,
            (CustomTimelineFilter value) =>
                update(request.copyWith(quoteFilter: value)),
          ),
          (
            t.aria.channelFilter,
            request.channelFilter,
            (CustomTimelineFilter value) =>
                update(request.copyWith(channelFilter: value)),
          ),
        ])
          _filterTile<CustomTimelineFilter>(
            context: context,
            title: title,
            valueLabel: _triStateLabel(current),
            values: CustomTimelineFilter.values,
            initialValue: current ?? CustomTimelineFilter.all,
            labelOf: (value) => _triStateLabel(value),
            update: updateFilter,
          ),
        _filterTile<CustomTimelineVisibilityFilter>(
          context: context,
          title: t.aria.visibilityFilter,
          valueLabel: _visibilityLabel(request.visibilityFilter),
          values: CustomTimelineVisibilityFilter.values,
          initialValue:
              request.visibilityFilter ?? CustomTimelineVisibilityFilter.all,
          labelOf: (value) => _visibilityLabel(value),
          update: (value) => update(request.copyWith(visibilityFilter: value)),
        ),
        if (sensitive != null && onSensitiveChanged != null)
          SwitchListTile(
            title: Text(t.misskey.withSensitive),
            subtitle: Text(t.aria.customTimelineSensitiveDescription),
            value: sensitive,
            onChanged: onSensitiveChanged,
          ),
      ],
    );
  }
}
