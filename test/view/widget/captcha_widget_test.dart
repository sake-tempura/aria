import 'package:aria/util/captcha.dart';
import 'package:aria/view/widget/captcha_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  testWidgets('testcaptcha passes only the exact answer on submit', (
    tester,
  ) async {
    final callbacks = <String?>[];
    Widget build(String? token) => ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: TempuraCaptchaWidget(
            meta: const MetaResponse(enableTestcaptcha: true),
            provider: TempuraCaptchaProvider.testcaptcha,
            serverUrl: Uri.parse('https://misskey.example'),
            token: token,
            onTokenChanged: callbacks.add,
          ),
        ),
      ),
    );

    await tester.pumpWidget(build(null));
    await tester.enterText(find.byType(TextField), 'wrong');
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(callbacks, [null]);
    expect(find.text('wrong'), findsNothing);

    await tester.enterText(find.byType(TextField), testcaptchaAnswer);
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(callbacks, [null, testcaptchaPassedToken]);

    await tester.pumpWidget(build(testcaptchaPassedToken));
    await tester.pump();
    expect(find.text('Test captcha passed!'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
