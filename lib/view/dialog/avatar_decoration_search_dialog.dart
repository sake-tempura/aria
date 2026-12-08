import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/misskey_provider.dart';
import '../widget/image_widget.dart';

class const AvatarDecorationSearchDialog({
  super.key,
  required final Account account,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final query = useState('');
    final results = useFuture(
      useMemoized(
        () => query.value.isEmpty
            ? Future.value(const <GetAvatarDecorationsResponse>[])
            : ref
                  .read(misskeyProvider(account))
                  .searchAvatarDecorations(
                    SearchAvatarDecorationsRequest(
                      query: query.value,
                      limit: 30,
                    ),
                  )
                  .then((results) => results.toList()),
        [query.value],
      ),
    );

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
            const SizedBox(height: 8.0),
            Flexible(
              child: switch (results) {
                AsyncSnapshot(hasData: true, :final data?) => ListView.builder(
                  shrinkWrap: true,
                  itemCount: data.length,
                  itemBuilder: (context, index) {
                    final decoration = data[index];
                    return ListTile(
                      leading: decoration.url != null
                          ? ImageWidget(
                              url: decoration.url.toString(),
                              width: 40.0,
                              height: 40.0,
                              fit: BoxFit.contain,
                            )
                          : const Icon(Icons.auto_awesome),
                      title: Text(decoration.name),
                      subtitle: decoration.description != null
                          ? Text(decoration.description!)
                          : null,
                    );
                  },
                ),
                AsyncSnapshot(hasError: true, :final error?) => Center(
                  child: Text('$error'),
                ),
                _ when query.value.isNotEmpty => const Center(
                  child: CircularProgressIndicator(),
                ),
                _ => Center(child: Text(t.aria.searchAvatarDecorationsHint)),
              },
            ),
          ],
        ),
      ),
    );
  }
}
