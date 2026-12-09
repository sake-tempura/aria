import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../util/captcha.dart';

class const TempuraCaptchaWidget({
  super.key,
  required final MetaResponse meta,
  required final TempuraCaptchaProvider provider,
  required final Uri serverUrl,
  required final String? token,
  required final void Function(String?) onTokenChanged,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (provider == TempuraCaptchaProvider.testcaptcha) {
      return _TestcaptchaWidget(token: token, onTokenChanged: onTokenChanged);
    }
    return _WebCaptchaWidget(
      meta: meta,
      provider: provider,
      serverUrl: serverUrl,
      darkMode: Theme.of(context).brightness == Brightness.dark,
      onTokenChanged: onTokenChanged,
    );
  }
}

class const _TestcaptchaWidget({
  required final String? token,
  required final void Function(String?) onTokenChanged,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inputController = useTextEditingController();
    if (token != null) {
      return Row(
        children: [
          Icon(
            Icons.check_circle,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8.0),
          Expanded(child: Text(t.aria.testcaptchaPassed)),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: inputController,
            decoration: InputDecoration(
              labelText: t.aria.captcha,
              helperText: t.aria.testcaptchaPrompt,
            ),
            maxLength: 128,
          ),
        ),
        const SizedBox(width: 8.0),
        FilledButton(
          onPressed: () {
            final passed = inputController.text == testcaptchaAnswer;
            onTokenChanged(passed ? testcaptchaPassedToken : null);
            if (!passed) {
              inputController.clear();
            }
          },
          child: Text(t.misskey.send),
        ),
      ],
    );
  }
}

class const _WebCaptchaWidget({
  required final MetaResponse meta,
  required final TempuraCaptchaProvider provider,
  required final Uri serverUrl,
  required final bool darkMode,
  required final void Function(String?) onTokenChanged,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final height = useState(switch (provider) {
      TempuraCaptchaProvider.mcaptcha || TempuraCaptchaProvider.cap => 80.0,
      _ => 78.0,
    });
    final html = useMemoized(
      () => buildCaptchaHtml(
        provider: provider,
        meta: meta,
        serverUrl: serverUrl,
        darkMode: darkMode,
      ),
      [provider, meta, serverUrl, darkMode],
    );

    return SizedBox(
      height: height.value,
      width: double.infinity,
      child: InAppWebView(
        initialData: InAppWebViewInitialData(
          data: html,
          baseUrl: WebUri.uri(serverUrl),
        ),
        initialSettings: InAppWebViewSettings(transparentBackground: true),
        onWebViewCreated: (controller) {
          controller.addJavaScriptHandler(
            handlerName: 'captcha',
            callback: (List<dynamic> arguments) {
              final type = arguments.isNotEmpty ? arguments[0] : null;
              if (type == 'success') {
                final token = arguments.length > 1 ? arguments[1] : null;
                if (token is String && token.isNotEmpty) {
                  onTokenChanged(token);
                }
              } else if (type == 'error' || type == 'expired') {
                onTokenChanged(null);
              }
            },
          );
          controller.addJavaScriptHandler(
            handlerName: 'captchaResize',
            callback: (List<dynamic> arguments) {
              final value = arguments.firstOrNull;
              if (value is num) {
                final next = value.toDouble().clamp(72.0, 500.0);
                if ((next - height.value).abs() > 4.0) {
                  height.value = next;
                }
              }
            },
          );
        },
      ),
    );
  }
}
