import 'package:aria/i18n/strings.g.dart';
import 'package:aria/provider/server_url_notifier_provider.dart';
import 'package:aria/view/widget/error_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

  testWidgets('shows reauthentication action for permission denied errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serverUrlNotifierProvider('misskey.tld')
              .overrideWithValue(Uri.parse('https://misskey.tld:4443')),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/@user@misskey.tld',
            routes: [
              GoRoute(
                path: '/login',
                builder: (_, state) => Scaffold(
                  body: Text('login ${state.uri.queryParameters['query']}'),
                ),
              ),
              GoRoute(
                path: '/:acct',
                builder: (_, _) => const Scaffold(
                  body: ErrorMessage(
                    error: MisskeyException(
                      id: 'error-id',
                      code: 'PERMISSION_DENIED',
                      message: 'server message',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(t.aria.reauthenticate), findsOneWidget);
    await tester.tap(find.text(t.aria.reauthenticate));
    await tester.pumpAndSettle();
    expect(find.text('login https://misskey.tld:4443'), findsOneWidget);
  });
}
