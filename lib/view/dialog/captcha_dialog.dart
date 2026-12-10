import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../util/captcha.dart';
import '../widget/captcha_widget.dart';

class const CaptchaDialog({
  super.key,
  required final MetaResponse meta,
  required final TempuraCaptchaProvider provider,
  required final Uri serverUrl,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captchaToken = useState<String?>(null);
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(t.aria.captcha),
      content: Shortcuts(
        shortcuts: disablingTextShortcuts,
        child: SizedBox(
          width: 420.0,
          child: TempuraCaptchaWidget(
            meta: meta,
            provider: provider,
            serverUrl: serverUrl,
            token: captchaToken.value,
            onTokenChanged: (token) => captchaToken.value = token,
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: captchaToken.value == null
              ? null
              : () => Navigator.of(context).pop(captchaToken.value),
          child: Text(t.misskey.continue_),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            foregroundColor: theme.colorScheme.primary,
            backgroundColor: theme.colorScheme.surfaceContainerLowest,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.misskey.cancel),
        ),
      ],
    );
  }
}
