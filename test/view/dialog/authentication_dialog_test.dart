import 'package:aria/view/dialog/authentication_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> openDialog(
    WidgetTester tester,
    void Function(AuthenticationResult?) onResult, {
    bool twoFactorEnabled = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                onResult(
                  await showDialog<AuthenticationResult>(
                    context: context,
                    builder: (context) => AuthenticationDialog(
                      twoFactorEnabled: twoFactorEnabled,
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('authentication dialog returns password without 2fa', (
    tester,
  ) async {
    AuthenticationResult? result;
    await openDialog(tester, (value) => result = value);

    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Continue'),
          )
          .enabled,
      isFalse,
    );
    await tester.enterText(find.byType(TextField).first, 'password');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(result?.password, 'password');
    expect(result?.token, isNull);
  });

  testWidgets('authentication dialog returns totp token', (tester) async {
    AuthenticationResult? result;
    await openDialog(tester, (value) => result = value, twoFactorEnabled: true);

    await tester.enterText(find.byType(TextField).at(0), 'password');
    await tester.enterText(find.byType(TextField).at(1), '123456');
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(result?.password, 'password');
    expect(result?.token, '123456');
  });

  testWidgets('authentication dialog supports backup codes', (tester) async {
    AuthenticationResult? result;
    await openDialog(tester, (value) => result = value, twoFactorEnabled: true);

    await tester.tap(find.text('Use the backup codes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'password');
    await tester.enterText(
      find.byType(TextField).at(1),
      'ABCDEFGHIJKLMNOPQRSTUVWXYZ012345',
    );
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(result?.token, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ012345');
  });

  testWidgets('authentication dialog rejects malformed totp', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                await showDialog<AuthenticationResult>(
                  context: context,
                  builder: (context) =>
                      const AuthenticationDialog(twoFactorEnabled: true),
                );
                completed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'password');
    await tester.enterText(find.byType(TextField).at(1), '12345');
    await tester.pump();

    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Continue'),
          )
          .enabled,
      isFalse,
    );
    expect(completed, isFalse);
  });
}
