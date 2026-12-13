import 'package:aria/model/account.dart';
import 'package:aria/provider/api/avatar_decorations_provider.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/view/dialog/avatar_decoration_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

const account = Account(host: 'misskey.tld', username: 'testuser');

void main() {
  testWidgets('uses showBehind for Tempura avatar decorations', (tester) async {
    UserAvatarDecoration? result;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          avatarDecorationsProvider(account)
              .overrideWith((ref) => <GetAvatarDecorationsResponse>[]),
          endpointsNotifierProvider(account.host)
              .overrideWithBuild((_, _) => ['search-avatar-decorations']),
          iNotifierProvider(account).overrideWithBuild((_, _) => null),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => Scaffold(
                  body: TextButton(
                    onPressed: () async {
                      final response =
                          await showDialog<(UserAvatarDecoration?,)>(
                            context: context,
                            builder: (context) => const AvatarDecorationDialog(
                              account: account,
                              decoration: UserAvatarDecoration(
                                id: 'deco1',
                                url: 'https://example.com/deco.png',
                              ),
                            ),
                          );
                      result = response?.$1;
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Attach'));
    await tester.pumpAndSettle();

    expect(result?.showBehind, isTrue);
    expect(result?.showBelow, isNull);
  });

  testWidgets('shows remote host banner for remote decorations', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          avatarDecorationsProvider(account)
              .overrideWith((ref) => <GetAvatarDecorationsResponse>[]),
          endpointsNotifierProvider(account.host)
              .overrideWithBuild((_, _) => ['search-avatar-decorations']),
          iNotifierProvider(account).overrideWithBuild((_, _) => null),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: AvatarDecorationDialog(
              account: account,
              decoration: UserAvatarDecoration(
                id: 'deco1',
                url: 'https://example.com/deco.png',
              ),
              decorationData: GetAvatarDecorationsResponse(
                id: 'deco1',
                name: 'remote decoration',
                host: 'remote.example',
                isRemote: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Remote: remote.example'), findsOneWidget);
  });
}
