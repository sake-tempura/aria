import 'dart:convert';

import 'package:misskey_dart/misskey_dart.dart';

enum TempuraCaptchaProvider {
  hcaptcha,
  recaptcha,
  turnstile,
  mcaptcha,
  cap,
  testcaptcha,
}

const testcaptchaAnswer = 'ai-chan-kawaii';
const testcaptchaPassedToken = 'testcaptcha-passed';

TempuraCaptchaProvider? tempuraCaptchaProvider(MetaResponse meta) {
  if (meta.enableHcaptcha ?? false) {
    return TempuraCaptchaProvider.hcaptcha;
  }
  if (meta.enableRecaptcha ?? false) {
    return TempuraCaptchaProvider.recaptcha;
  }
  if (meta.enableTurnstile ?? false) {
    return TempuraCaptchaProvider.turnstile;
  }
  if (meta.enableMcaptcha ?? false) {
    return TempuraCaptchaProvider.mcaptcha;
  }
  if (meta.enableCap ?? false) {
    return TempuraCaptchaProvider.cap;
  }
  if (meta.enableTestcaptcha ?? false) {
    return TempuraCaptchaProvider.testcaptcha;
  }
  return null;
}

Map<String, dynamic> signinCaptchaResponseFields(
  TempuraCaptchaProvider provider,
  String token,
) {
  final key = switch (provider) {
    TempuraCaptchaProvider.hcaptcha => 'hcaptcha-response',
    TempuraCaptchaProvider.recaptcha => 'g-recaptcha-response',
    TempuraCaptchaProvider.turnstile => 'turnstile-response',
    TempuraCaptchaProvider.mcaptcha => 'm-captcha-response',
    TempuraCaptchaProvider.cap => 'cap-response',
    TempuraCaptchaProvider.testcaptcha => 'testcaptcha-response',
  };
  return {key: token};
}

Uri mcaptchaWidgetUrl(Uri instanceUrl, String sitekey) {
  final base = instanceUrl.toString().endsWith('/')
      ? instanceUrl
      : Uri.parse('$instanceUrl/');
  return base.resolve('/widget?sitekey=${Uri.encodeComponent(sitekey)}');
}

Uri? capUrl(Uri? instanceUrl, String path) {
  if (instanceUrl == null) {
    return null;
  }
  final raw = instanceUrl.toString().trim();
  if (raw.isEmpty) {
    return null;
  }
  final base = raw.endsWith('/') ? raw : '$raw/';
  return Uri.tryParse(base)?.resolve(path);
}

String captchaHostWithPort(Uri uri) {
  return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
}

String _jsString(String value) => jsonEncode(value);

String _externalCaptchaHtml({
  required String scriptUrl,
  required String apiObject,
  required String sitekey,
  required bool darkMode,
}) {
  final escapedSitekey = _jsString(sitekey);
  return '''
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
html, body { margin: 0; padding: 0; background: transparent; }
#captcha { width: 100%; }
</style>
<script src="$scriptUrl"></script>
</head>
<body>
<div id="captcha"></div>
<script>
function captchaCallback(type, token) {
  window.flutter_inappwebview.callHandler('captcha', type, token || '');
}
function renderCaptcha() {
  if (!window.$apiObject) {
    setTimeout(renderCaptcha, 100);
    return;
  }
  window.$apiObject.render(document.getElementById('captcha'), {
    sitekey: $escapedSitekey,
    theme: ${_jsString(darkMode ? 'dark' : 'light')},
    callback: function(token) { captchaCallback('success', token); },
    'error-callback': function() { captchaCallback('error'); },
    'expired-callback': function() { captchaCallback('expired'); }
  });
}
renderCaptcha();
function reportCaptchaSize() {
  var height = Math.max(
    document.body ? document.body.scrollHeight : 0,
    document.documentElement ? document.documentElement.scrollHeight : 0
  );
  window.flutter_inappwebview.callHandler('captchaResize', height);
}
setInterval(reportCaptchaSize, 500);
reportCaptchaSize();
</script>
</body>
</html>''';
}

String buildCaptchaHtml({
  required TempuraCaptchaProvider provider,
  required MetaResponse meta,
  required Uri serverUrl,
  required bool darkMode,
}) {
  switch (provider) {
    case TempuraCaptchaProvider.hcaptcha:
      return _externalCaptchaHtml(
        scriptUrl: 'https://js.hcaptcha.com/1/api.js?render=explicit&recaptchacompat=off',
        apiObject: 'hcaptcha',
        sitekey: meta.hcaptchaSiteKey ?? '',
        darkMode: darkMode,
      );
    case TempuraCaptchaProvider.recaptcha:
      return _externalCaptchaHtml(
        scriptUrl: 'https://www.recaptcha.net/recaptcha/api.js?render=explicit',
        apiObject: 'grecaptcha',
        sitekey: meta.recaptchaSiteKey ?? '',
        darkMode: darkMode,
      );
    case TempuraCaptchaProvider.turnstile:
      return _externalCaptchaHtml(
        scriptUrl: 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit',
        apiObject: 'turnstile',
        sitekey: meta.turnstileSiteKey ?? '',
        darkMode: darkMode,
      );
    case TempuraCaptchaProvider.mcaptcha:
      final instanceUrl = meta.mcaptchaInstanceUrl;
      if (instanceUrl == null) {
        return '<!doctype html><html><body></body></html>';
      }
      final src = mcaptchaWidgetUrl(instanceUrl, meta.mcaptchaSiteKey ?? '');
      return '''
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
html, body, iframe { margin: 0; padding: 0; border: 0; width: 100%; height: 100%; background: transparent; }
</style>
</head>
<body>
<iframe src="$src" title="mCaptcha"></iframe>
<script>
window.addEventListener('message', function(message) {
  var origin;
  try {
    origin = new URL(message.origin);
  } catch (_) {
    return;
  }
  if (origin.host !== ${_jsString(captchaHostWithPort(instanceUrl))}) {
    return;
  }
  if (message.data && message.data.token) {
    window.flutter_inappwebview.callHandler('captcha', 'success', String(message.data.token));
  }
});
</script>
</body>
</html>''';
    case TempuraCaptchaProvider.cap:
      final instanceUrl = meta.capInstanceUrl;
      final capApiEndpoint = capUrl(
        instanceUrl,
        '${Uri.encodeComponent(meta.capSiteKey ?? '')}/',
      );
      final wasmUrl = capUrl(instanceUrl, 'assets/cap_wasm_bg.wasm');
      final hashwxUrl = capUrl(instanceUrl, 'assets/hashwx.wasm');
      final widgetUrl = capUrl(instanceUrl, 'assets/widget.js');
      if (capApiEndpoint == null ||
          wasmUrl == null ||
          hashwxUrl == null ||
          widgetUrl == null) {
        return '<!doctype html><html><body></body></html>';
      }
      return '''
<!doctype html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
html, body { margin: 0; padding: 0; background: transparent; }
cap-widget { display: block; width: 100%; }
</style>
<script>
window.CAP_CUSTOM_WASM_URL = ${_jsString(wasmUrl.toString())};
window.CAP_CUSTOM_HASHWX_URL = ${_jsString(hashwxUrl.toString())};
</script>
<script src="$widgetUrl"></script>
</head>
<body>
<cap-widget data-cap-api-endpoint="$capApiEndpoint"></cap-widget>
<script>
var capWidget = document.querySelector('cap-widget');
capWidget.addEventListener('solve', function(event) {
  window.flutter_inappwebview.callHandler('captcha', 'success', event.detail.token || '');
});
capWidget.addEventListener('error', function() {
  window.flutter_inappwebview.callHandler('captcha', 'error');
});
capWidget.addEventListener('reset', function() {
  window.flutter_inappwebview.callHandler('captcha', 'expired');
});
function reportCaptchaSize() {
  var height = Math.max(
    document.body ? document.body.scrollHeight : 0,
    document.documentElement ? document.documentElement.scrollHeight : 0
  );
  window.flutter_inappwebview.callHandler('captchaResize', height);
}
setInterval(reportCaptchaSize, 500);
reportCaptchaSize();
</script>
</body>
</html>''';
    case TempuraCaptchaProvider.testcaptcha:
      return '';
  }
}

ContactFormSubmitRequest contactFormSubmitRequestWithCaptcha(
  ContactFormSubmitRequest request,
  TempuraCaptchaProvider? provider,
  String? token,
) {
  return ContactFormSubmitRequest(
    subject: request.subject,
    content: request.content,
    replyMethod: request.replyMethod,
    email: request.email,
    misskeyUsername: request.misskeyUsername,
    name: request.name,
    category: request.category,
    hcaptchaResponse: provider == TempuraCaptchaProvider.hcaptcha
        ? token
        : null,
    recaptchaResponse: provider == TempuraCaptchaProvider.recaptcha
        ? token
        : null,
    turnstileResponse: provider == TempuraCaptchaProvider.turnstile
        ? token
        : null,
    mcaptchaResponse: provider == TempuraCaptchaProvider.mcaptcha
        ? token
        : null,
    capResponse: provider == TempuraCaptchaProvider.cap ? token : null,
    testcaptchaResponse: provider == TempuraCaptchaProvider.testcaptcha
        ? token
        : null,
  );
}
