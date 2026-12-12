import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../../constant/max_content_width.dart';
import '../../../constant/shortcuts.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/account.dart';
import '../../../provider/api/endpoints_notifier_provider.dart';
import '../../../provider/api/misskey_provider.dart';
import '../../widget/error_message.dart';
import '../../widget/image_widget.dart';

class const FederationInstancesPage({super.key, required final Account account})
    extends HookConsumerWidget {
  static const pageSize = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpoints = ref.watch(endpointsNotifierProvider(account.host)).value;
    final supported = endpoints?.contains('federation/instances') ?? false;
    final hostController = useTextEditingController();
    final softwareController = useTextEditingController();
    final hostQuery = useState('');
    final softwareQuery = useState('');
    final items = useState<List<FederationShowInstanceResponse>>([]);
    final loading = useState(false);
    final loadingMore = useState(false);
    final error = useState<Object?>(null);
    final stackTrace = useState<StackTrace?>(null);
    final hasMore = useState(true);
    final requestId = useRef(0);

    Future<void> load({required bool reset}) async {
      final id = ++requestId.value;
      if (reset) {
        loading.value = true;
        items.value = [];
        hasMore.value = true;
      } else {
        loadingMore.value = true;
      }
      error.value = null;
      stackTrace.value = null;
      try {
        final result = await ref
            .read(misskeyProvider(account))
            .federation
            .instances(
              FederationInstancesRequest(
                host: hostQuery.value.isEmpty ? null : hostQuery.value,
                softwareName: softwareQuery.value.isEmpty
                    ? null
                    : softwareQuery.value,
                limit: pageSize,
                offset: reset ? 0 : items.value.length,
                sort: '+pubSub',
              ),
            );
        if (id != requestId.value) return;
        final list = result.toList();
        items.value = reset ? list : [...items.value, ...list];
        hasMore.value = list.length >= pageSize;
      } catch (e, st) {
        if (id == requestId.value) {
          error.value = e;
          stackTrace.value = st;
        }
      } finally {
        if (id == requestId.value) {
          loading.value = false;
          loadingMore.value = false;
        }
      }
    }

    useEffect(() {
      Timer? timer;
      void listener() {
        timer?.cancel();
        timer = Timer(const Duration(milliseconds: 300), () {
          hostQuery.value = hostController.text.trim();
          softwareQuery.value = softwareController.text.trim();
        });
      }

      hostController.addListener(listener);
      softwareController.addListener(listener);
      return () {
        timer?.cancel();
        hostController.removeListener(listener);
        softwareController.removeListener(listener);
      };
    }, [hostController, softwareController]);

    useEffect(() {
      if (supported) {
        load(reset: true);
      }
      return null;
    }, [hostQuery.value, softwareQuery.value, supported]);

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.federationInstances)),
      body: !supported
          ? Center(child: Text(t.aria.featureNotSupported))
          : ListView(
              children: [
                Center(
                  child: Container(
                    width: maxContentWidth,
                    margin: const EdgeInsets.all(8.0),
                    child: Shortcuts(
                      shortcuts: disablingTextShortcuts,
                      child: Column(
                        children: [
                          TextField(
                            controller: hostController,
                            decoration: InputDecoration(
                              labelText: t.aria.hostFilter,
                              prefixIcon: const Icon(Icons.dns),
                            ),
                          ),
                          const SizedBox(height: 8.0),
                          TextField(
                            controller: softwareController,
                            decoration: InputDecoration(
                              labelText: t.aria.softwareNameFilter,
                              prefixIcon: const Icon(Icons.apps),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (error.value case final errorValue?)
                  Center(
                    child: Container(
                      width: maxContentWidth,
                      margin: const EdgeInsets.all(8.0),
                      child: ErrorMessage(
                        error: errorValue,
                        stackTrace: stackTrace.value,
                      ),
                    ),
                  )
                else if (loading.value)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (items.value.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(t.misskey.nothing),
                    ),
                  )
                else ...[
                  for (final instance in items.value)
                    Center(
                      child: Container(
                        width: maxContentWidth,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 4.0,
                        ),
                        child: Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: instance.iconUrl != null
                                ? ImageWidget(
                                    url: instance.iconUrl.toString(),
                                    width: 36.0,
                                    height: 36.0,
                                  )
                                : const Icon(Icons.dns),
                            title: Text(instance.host),
                            subtitle: Text(
                              [
                                if (instance.name case final name?
                                    when name.isNotEmpty)
                                  name,
                                if (instance.softwareName case final software?)
                                  '$software ${instance.softwareVersion ?? ''}'
                                      .trim(),
                                '${t.misskey.users}: ${instance.usersCount ?? 0}',
                                '${t.misskey.notes}: ${instance.notesCount ?? 0}',
                                if (instance.isSuspended) t.misskey.suspended,
                                if (instance.isNotResponding)
                                  t.misskey.notResponding,
                                if (instance.isQuarantineLimited ?? false)
                                  t.aria.quarantined,
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.navigate_next),
                            onTap: () => context.push(
                              '/$account/servers/${instance.host}',
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (hasMore.value)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: loadingMore.value
                            ? const CircularProgressIndicator()
                            : FilledButton.tonal(
                                onPressed: () => load(reset: false),
                                child: Text(t.misskey.loadMore),
                              ),
                      ),
                    ),
                ],
                const SizedBox(height: 16.0),
              ],
            ),
    );
  }
}
