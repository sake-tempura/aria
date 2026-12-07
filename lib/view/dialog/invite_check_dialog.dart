import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/future_with_dialog.dart';
import '../widget/time_widget.dart';

class const InviteCheckDialog({super.key, required final Account account})
    extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = useTextEditingController();
    final result = useState<InviteCheckResponse?>(null);

    return AlertDialog(
      title: Text(t.aria.checkInviteCode),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: t.aria.inviteCode,
              suffixIcon: IconButton(
                onPressed: () async {
                  final response = await futureWithDialog(
                    context,
                    ref
                        .read(misskeyProvider(account))
                        .inviteCheck(
                          InviteCheckRequest(code: controller.text.trim()),
                        ),
                  );
                  if (response != null) result.value = response;
                },
                icon: const Icon(Icons.search),
              ),
            ),
            onSubmitted: (_) {},
          ),
          if (result.value case final value?) ...[
            const SizedBox(height: 12.0),
            ListTile(
              leading: Icon(
                value.isValid ? Icons.check_circle : Icons.error,
                color: value.isValid
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
              title: Text(
                value.isValid ? t.aria.inviteValid : t.aria.inviteInvalid,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (value.expiresAt != null)
                    TimeWidget(time: value.expiresAt),
                  if (value.skipEmailAuth) Text(t.aria.inviteSkipsEmail),
                  if (value.skipApproval) Text(t.aria.inviteSkipsApproval),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
