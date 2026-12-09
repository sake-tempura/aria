import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';

typedef AuthenticationResult = ({String password, String? token});

class const AuthenticationDialog({
  super.key,
  required final bool twoFactorEnabled,
}) extends HookWidget {
  static final _totpPattern = RegExp(r'^[0-9]{6}$');
  static final _backupCodePattern = RegExp(r'^[A-Z0-9]{32}$');

  @override
  Widget build(BuildContext context) {
    final passwordController = useTextEditingController();
    final tokenController = useTextEditingController();
    final password = useState('');
    final token = useState('');
    final useBackupCode = useState(false);
    final theme = Theme.of(context);

    bool validToken() {
      return useBackupCode.value
          ? _backupCodePattern.hasMatch(token.value)
          : _totpPattern.hasMatch(token.value);
    }

    final canSubmit =
        password.value.isNotEmpty && (!twoFactorEnabled || validToken());

    void submit() {
      if (!canSubmit) return;
      Navigator.of(context).pop((
        password: passwordController.text,
        token: twoFactorEnabled ? tokenController.text.trim() : null,
      ));
    }

    return AlertDialog(
      title: Text(t.misskey.authentication),
      content: Shortcuts(
        shortcuts: disablingTextShortcuts,
        child: SizedBox(
          width: 420.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48.0),
              const SizedBox(height: 16.0),
              Text(t.misskey.authenticationRequiredToContinue),
              const SizedBox(height: 16.0),
              TextField(
                controller: passwordController,
                autofocus: true,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: t.misskey.password,
                  prefixIcon: const Icon(Icons.password),
                ),
                textInputAction: twoFactorEnabled
                    ? TextInputAction.next
                    : TextInputAction.done,
                onChanged: (value) => password.value = value,
                onSubmitted: (_) {
                  if (!twoFactorEnabled) submit();
                },
                onTapOutside: (_) => primaryFocus?.unfocus(),
              ),
              if (twoFactorEnabled) ...[
                const SizedBox(height: 12.0),
                TextField(
                  controller: tokenController,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  keyboardType: useBackupCode.value
                      ? TextInputType.visiblePassword
                      : TextInputType.number,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(
                      useBackupCode.value ? 32 : 6,
                    ),
                    if (useBackupCode.value)
                      FilteringTextInputFormatter.allow(RegExp('[A-Z0-9]'))
                    else
                      FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    labelText: '${t.misskey.token} (${t.misskey.x2fa})',
                    prefixIcon: Icon(
                      useBackupCode.value ? Icons.key : Icons.pin,
                    ),
                  ),
                  textInputAction: TextInputAction.done,
                  onChanged: (value) => token.value = value,
                  onSubmitted: (_) => submit(),
                  onTapOutside: (_) => primaryFocus?.unfocus(),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () {
                      useBackupCode.value = !useBackupCode.value;
                      tokenController.clear();
                      token.value = '';
                    },
                    child: Text(
                      useBackupCode.value
                          ? t.misskey.useTotp
                          : t.misskey.useBackupCode,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: canSubmit ? submit : null,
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
