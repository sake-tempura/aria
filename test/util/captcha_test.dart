import 'package:aria/util/captcha.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  const baseRequest = ContactFormSubmitRequest(
    subject: 'subject',
    content: 'content content content',
    replyMethod: ContactFormReplyMethod.misskey,
    misskeyUsername: 'user@example.com',
  );

  test('contact form captcha provider follows Tempura priority', () {
    const allEnabled = MetaResponse(
      enableHcaptcha: true,
      enableRecaptcha: true,
      enableTurnstile: true,
      enableMcaptcha: true,
      enableCap: true,
      enableTestcaptcha: true,
    );
    expect(tempuraCaptchaProvider(allEnabled), TempuraCaptchaProvider.hcaptcha);
    expect(
      tempuraCaptchaProvider(
        const MetaResponse(enableRecaptcha: true, enableTestcaptcha: true),
      ),
      TempuraCaptchaProvider.recaptcha,
    );
    expect(
      tempuraCaptchaProvider(
        const MetaResponse(enableTurnstile: true, enableTestcaptcha: true),
      ),
      TempuraCaptchaProvider.turnstile,
    );
    expect(
      tempuraCaptchaProvider(
        const MetaResponse(enableMcaptcha: true, enableTestcaptcha: true),
      ),
      TempuraCaptchaProvider.mcaptcha,
    );
    expect(
      tempuraCaptchaProvider(
        const MetaResponse(enableCap: true, enableTestcaptcha: true),
      ),
      TempuraCaptchaProvider.cap,
    );
    expect(
      tempuraCaptchaProvider(const MetaResponse(enableTestcaptcha: true)),
      TempuraCaptchaProvider.testcaptcha,
    );
    expect(tempuraCaptchaProvider(const MetaResponse()), isNull);
  });

  test('captcha token is mapped to the selected request field only', () {
    final cases = {
      TempuraCaptchaProvider.hcaptcha: 'hcaptcha-response',
      TempuraCaptchaProvider.recaptcha: 'g-recaptcha-response',
      TempuraCaptchaProvider.turnstile: 'cf-turnstile-response',
      TempuraCaptchaProvider.mcaptcha: 'm-captcha-response',
      TempuraCaptchaProvider.cap: 'cap-response',
      TempuraCaptchaProvider.testcaptcha: 'testcaptcha-response',
    };
    for (final entry in cases.entries) {
      final request = contactFormSubmitRequestWithCaptcha(
        baseRequest,
        entry.key,
        'token',
      ).toJson();
      expect(request[entry.value], 'token');
      for (final otherKey in cases.values) {
        if (otherKey != entry.value) {
          expect(request.containsKey(otherKey), isFalse);
        }
      }
    }
  });

  test('signin captcha token uses the signin-specific response keys', () {
    final cases = {
      TempuraCaptchaProvider.hcaptcha: 'hcaptcha-response',
      TempuraCaptchaProvider.recaptcha: 'g-recaptcha-response',
      TempuraCaptchaProvider.turnstile: 'turnstile-response',
      TempuraCaptchaProvider.mcaptcha: 'm-captcha-response',
      TempuraCaptchaProvider.cap: 'cap-response',
      TempuraCaptchaProvider.testcaptcha: 'testcaptcha-response',
    };
    for (final entry in cases.entries) {
      final fields = signinCaptchaResponseFields(entry.key, 'token');
      expect(fields, {entry.value: 'token'});
    }
  });

  test('external captcha html uses Tempura script urls and callbacks', () {
    const meta = MetaResponse(
      hcaptchaSiteKey: 'hcaptcha-key',
      recaptchaSiteKey: 'recaptcha-key',
      turnstileSiteKey: 'turnstile-key',
    );
    final serverUrl = Uri.parse('https://misskey.example');

    expect(
      buildCaptchaHtml(
        provider: TempuraCaptchaProvider.hcaptcha,
        meta: meta,
        serverUrl: serverUrl,
        darkMode: false,
      ),
      contains(
        'https://js.hcaptcha.com/1/api.js?render=explicit&recaptchacompat=off',
      ),
    );
    expect(
      buildCaptchaHtml(
        provider: TempuraCaptchaProvider.recaptcha,
        meta: meta,
        serverUrl: serverUrl,
        darkMode: false,
      ),
      contains('https://www.recaptcha.net/recaptcha/api.js?render=explicit'),
    );
    final turnstile = buildCaptchaHtml(
      provider: TempuraCaptchaProvider.turnstile,
      meta: meta,
      serverUrl: serverUrl,
      darkMode: false,
    );
    expect(
      turnstile,
      contains(
        'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit',
      ),
    );
    expect(turnstile, contains("callHandler('captcha', type"));
    expect(turnstile, contains("callHandler('captchaResize', height"));
  });

  test('mcaptcha html resolves widget URL from the instance root', () {
    final serverUrl = Uri.parse('http://localhost:61812/');
    final html = buildCaptchaHtml(
      provider: TempuraCaptchaProvider.mcaptcha,
      meta: MetaResponse(
        mcaptchaSiteKey: 'site key',
        mcaptchaInstanceUrl: Uri.parse('http://localhost:61812'),
      ),
      serverUrl: serverUrl,
      darkMode: false,
    );

    expect(
      mcaptchaWidgetUrl(serverUrl, 'site key').toString(),
      'http://localhost:61812/widget?sitekey=site%20key',
    );
    expect(html, contains('http://localhost:61812/widget?sitekey=site%20key'));
    expect(html, contains('message.data.token'));
  });

  test('cap html uses Tempura asset paths and encoded endpoint', () {
    final serverUrl = Uri.parse('https://misskey.example/base');
    final html = buildCaptchaHtml(
      provider: TempuraCaptchaProvider.cap,
      meta: MetaResponse(
        capSiteKey: 'cap key',
        capInstanceUrl: Uri.parse('https://cap.example'),
      ),
      serverUrl: serverUrl,
      darkMode: false,
    );

    expect(html, contains('https://cap.example/assets/cap_wasm_bg.wasm'));
    expect(html, contains('https://cap.example/assets/hashwx.wasm'));
    expect(html, contains('https://cap.example/assets/widget.js'));
    expect(
      html,
      contains('data-cap-api-endpoint="https://cap.example/cap%20key/"'),
    );
    expect(html, contains("addEventListener('solve'"));
  });
}
