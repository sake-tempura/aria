import 'package:aria/util/captcha.dart';
import 'package:aria/view/dialog/captcha_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  testWidgets('captcha dialog returns the passed testcaptcha token', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showDialog<String>(
                    context: context,
                    builder: (context) => CaptchaDialog(
                      meta: const MetaResponse(enableTestcaptcha: true),
                      provider: TempuraCaptchaProvider.testcaptcha,
                      serverUrl: Uri.parse('https://misskey.example'),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Continue'),
          )
          .enabled,
      isFalse,
    );

    await tester.enterText(find.byType(TextField), testcaptchaAnswer);
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Continue'),
          )
          .enabled,
      isTrue,
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(result, testcaptchaPassedToken);
  });
}
