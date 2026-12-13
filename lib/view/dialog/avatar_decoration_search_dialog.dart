import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../widget/image_widget.dart';
import 'avatar_decoration_dialog.dart';

class const AvatarDecorationSearchDialog({
  super.key,
  required final Account account,
}) extends HookConsumerWidget {
  static const pageSize = 50;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final query = useState('');
    final selectedOrigin = useState<Origin?>(null);
    final decorations = useState<List<GetAvatarDecorationsResponse>>([]);
    final loading = useState(false);
    final error = useState<Object?>(null);
    final hasMore = useState(false);
    final requestId = useRef(0);
    final i = ref.watch(iNotifierProvider(account)).value;
    final canUseRemote = i?.policies?.canUseRemoteIconDecorations ?? false;
    final effectiveOrigin =
        selectedOrigin.value ?? (canUseRemote ? Origin.combined : Origin.local);

    Future<void> load({required bool reset}) async {
      final id = ++requestId.value;
      loading.value = true;
      error.value = null;
      if (reset) {
        decorations.value = [];
        hasMore.value = false;
      }
      final offset = reset ? 0 : decorations.value.length;
      try {
        final response = await ref
            .read(misskeyProvider(account))
            .searchAvatarDecorations(
              SearchAvatarDecorationsRequest(
                query: query.value,
                origin: effectiveOrigin,
                limit: pageSize,
                offset: offset,
              ),
            );
        if (id != requestId.value) return;
        final results = response.toList();
        decorations.value = reset
            ? results
            : [...decorations.value, ...results];
        hasMore.value = results.length >= pageSize;
      } catch (e) {
        if (id == requestId.value) {
          error.value = e;
        }
      } finally {
        if (id == requestId.value) {
          loading.value = false;
        }
      }
    }

    useEffect(() {
      Timer? timer;
      var previousText = controller.text;
      void listener() {
        final text = controller.text;
        if (text == previousText) return;
        previousText = text;
        requestId.value++;
        decorations.value = [];
        hasMore.value = false;
        loading.value = true;
        timer?.cancel();
        timer = Timer(const Duration(milliseconds: 300), () {
          query.value = text.trim();
        });
      }

      controller.addListener(listener);
      return () {
        timer?.cancel();
        controller.removeListener(listener);
      };
    }, [controller]);

    useEffect(() {
      load(reset: true);
      return null;
    }, [query.value, effectiveOrigin]);

    useEffect(() {
      return () => requestId.value++;
    }, []);

    Future<void> selectDecoration(
      GetAvatarDecorationsResponse decoration,
    ) async {
      final result = await showDialog<(UserAvatarDecoration?,)>(
        context: context,
        builder: (context) => AvatarDecorationDialog(
          account: account,
          decoration: UserAvatarDecoration(
            id: decoration.id,
            url: decoration.url.toString(),
          ),
          decorationData: decoration,
        ),
      );
      if (!context.mounted) return;
      if (result case (final selected?,)) {
        context.pop(selected);
      }
    }

    String? decorationSubtitle(GetAvatarDecorationsResponse decoration) {
      final lines = [
        if (decoration.isRemote)
          if (decoration.host != null)
            '${t.misskey.remote}: ${decoration.host}'
          else
            t.misskey.remote,
        if (decoration.description case final description?
            when description.isNotEmpty)
          description,
      ];
      return lines.isEmpty ? null : lines.join('\n');
    }

    List<Widget> buildDecorationTiles(
      List<GetAvatarDecorationsResponse> results,
    ) {
      final grouped = results.groupListsBy(
        (decoration) => decoration.category ?? '',
      );
      return [
        for (final entry in grouped.entries) ...[
          if (entry.key.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Text(
                entry.key,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          for (final decoration in entry.value)
            ListTile(
              leading: decoration.url != null
                  ? ImageWidget(
                      url: decoration.url.toString(),
                      width: 40.0,
                      height: 40.0,
                      fit: BoxFit.contain,
                    )
                  : const Icon(Icons.auto_awesome),
              title: Text(decoration.name),
              subtitle: switch (decorationSubtitle(decoration)) {
                final subtitle? => Text(subtitle),
                _ => null,
              },
              isThreeLine:
                  decoration.isRemote && decoration.description != null,
              onTap: () => selectDecoration(decoration),
            ),
        ],
      ];
    }

    return AlertDialog(
      title: Text(t.aria.searchAvatarDecorations),
      content: SizedBox(
        width: 400.0,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: t.misskey.search,
                suffixIcon: IconButton(
                  onPressed: () => query.value = controller.text.trim(),
                  icon: const Icon(Icons.search),
                ),
              ),
              onSubmitted: (value) => query.value = value.trim(),
            ),
            if (canUseRemote)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: SegmentedButton<Origin>(
                  segments: [
                    ButtonSegment(
                      value: Origin.local,
                      label: Text(t.misskey.local),
                    ),
                    ButtonSegment(
                      value: Origin.remote,
                      label: Text(t.misskey.remote),
                    ),
                    ButtonSegment(
                      value: Origin.combined,
                      label: Text(t.misskey.all),
                    ),
                  ],
                  selected: {effectiveOrigin},
                  onSelectionChanged: (selection) =>
                      selectedOrigin.value = selection.first,
                ),
              ),
            const SizedBox(height: 8.0),
            Flexible(
              child: switch ((decorations.value, loading.value, error.value)) {
                (final results, _, final error?) when results.isEmpty => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('$error'),
                      TextButton(
                        onPressed: () => load(reset: true),
                        child: Text(t.misskey.retry),
                      ),
                    ],
                  ),
                ),
                (final results, true, _) when results.isEmpty => const Center(
                  child: CircularProgressIndicator(),
                ),
                (final results, _, _) when results.isEmpty => Center(
                  child: Text(t.misskey.nothing),
                ),
                (final results, _, final error?) => ListView(
                  shrinkWrap: true,
                  children: [
                    ...buildDecorationTiles(results),
                    const Divider(),
                    Text('$error'),
                    TextButton(
                      onPressed: loading.value
                          ? null
                          : () => load(reset: false),
                      child: Text(t.misskey.retry),
                    ),
                  ],
                ),
                (final results, _, _) => ListView(
                  shrinkWrap: true,
                  children: [
                    ...buildDecorationTiles(results),
                    if (hasMore.value)
                      TextButton.icon(
                        onPressed: loading.value
                            ? null
                            : () => load(reset: false),
                        icon: loading.value
                            ? const SizedBox(
                                width: 16.0,
                                height: 16.0,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.0,
                                ),
                              )
                            : const Icon(Icons.more_horiz),
                        label: Text(t.misskey.loadMore),
                      )
                    else if (loading.value)
                      const Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                  ],
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
