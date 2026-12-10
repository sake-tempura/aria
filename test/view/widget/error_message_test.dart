import 'package:aria/i18n/strings.g.dart';
import 'package:aria/view/widget/error_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  testWidgets('shows reaction-specific error messages', (tester) async {
    Future<void> pumpError(String code) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: ErrorMessage(
                error: MisskeyException(
                  id: 'error-id',
                  code: code,
                  message: 'server message',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpError('ALREADY_REACTED');
    expect(find.text(t.aria.alreadyReacted), findsOneWidget);

    await pumpError('TOO_MANY_REACTIONS');
    expect(find.text(t.aria.tooManyReactions), findsOneWidget);

    await pumpError('NOT_REACTED');
    expect(find.text(t.aria.notReacted), findsOneWidget);
  });
}
