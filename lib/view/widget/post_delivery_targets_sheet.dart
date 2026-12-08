import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/misskey_provider.dart';

class const PostDeliveryTargetsSheetResult({
  final NoteDeliveryTargets? targets,
  final bool remove = false,
});

class const PostDeliveryTargetsSheet({
  super.key,
  required final Account account,
  required final NoteDeliveryTargets? initialValue,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = useState(initialValue?.mode ?? NoteDeliveryTargetMode.include);
    final selectedHosts = useState(initialValue?.hosts.toSet() ?? <String>{});
    final serversFuture = useMemoized(
      () => ref.read(misskeyProvider(account)).i.followersServers(),
    );
    final servers = useFuture(serversFuture);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      builder: (context, scrollController) => Column(
        children: [
          ListTile(title: Text(t.aria.deliveryTargets)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: SegmentedButton<NoteDeliveryTargetMode>(
              segments: [
                ButtonSegment(
                  value: NoteDeliveryTargetMode.include,
                  label: Text(t.aria.deliveryTargetInclude),
                ),
                ButtonSegment(
                  value: NoteDeliveryTargetMode.exclude,
                  label: Text(t.aria.deliveryTargetExclude),
                ),
              ],
              selected: {mode.value},
              onSelectionChanged: (selection) => mode.value = selection.first,
            ),
          ),
          Expanded(
            child: switch (servers) {
              AsyncSnapshot(hasError: true) => Center(
                child: Text(t.misskey.error),
              ),
              AsyncSnapshot(hasData: false) => const Center(
                child: CircularProgressIndicator(),
              ),
              AsyncSnapshot(data: final response?) => ListView.builder(
                controller: scrollController,
                itemCount: response.servers.length,
                itemBuilder: (context, index) {
                  final server = response.servers[index];
                  return CheckboxListTile(
                    value: selectedHosts.value.contains(server.host),
                    title: Text(server.name ?? server.host),
                    subtitle: Text('${server.host} (${server.followersCount})'),
                    secondary: server.iconUrl != null
                        ? Image.network(
                            server.iconUrl.toString(),
                            width: 32.0,
                            height: 32.0,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.public),
                          )
                        : const Icon(Icons.public),
                    onChanged: (value) {
                      final next = selectedHosts.value.toSet();
                      if (value ?? false) {
                        next.add(server.host);
                      } else {
                        next.remove(server.host);
                      }
                      selectedHosts.value = next;
                    },
                  );
                },
              ),
              _ => const SizedBox.shrink(),
            },
          ),
          SafeArea(
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              children: [
                if (initialValue != null)
                  TextButton(
                    onPressed: () => context.pop(
                      const PostDeliveryTargetsSheetResult(remove: true),
                    ),
                    child: Text(t.misskey.remove),
                  ),
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(t.misskey.cancel),
                ),
                FilledButton(
                  onPressed: () => context.pop(
                    PostDeliveryTargetsSheetResult(
                      targets: NoteDeliveryTargets(
                        mode: mode.value,
                        hosts: selectedHosts.value.toList()..sort(),
                      ),
                    ),
                  ),
                  child: Text(t.misskey.save),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
