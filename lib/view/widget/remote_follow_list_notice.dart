import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/user_notifier_provider.dart';

class const RemoteFollowListNotice({
  super.key,
  required final Account account,
  required final String userId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userNotifierProvider(account, userId: userId)).value;
    if (user?.host == null) {
      return const SizedBox.shrink();
    }

    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 8.0, left: 8.0, right: 8.0),
        padding: const EdgeInsets.all(12.0),
        width: maxContentWidth,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Row(
          spacing: 8.0,
          children: [
            Icon(
              Icons.info_outline,
              color: Theme.of(context).colorScheme.primary,
            ),
            Expanded(child: Text(t.aria.remoteFollowListPartialNotice)),
          ],
        ),
      ),
    );
  }
}
