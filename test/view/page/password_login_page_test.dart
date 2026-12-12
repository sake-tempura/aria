import 'package:aria/provider/misskey_servers_provider.dart';
import 'package:aria/view/page/password_login_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('password login form scrolls instead of overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [misskeyServersProvider.overrideWith((ref) => [])],
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              final mediaQuery = MediaQuery.of(context);
              return MediaQuery(
                data: mediaQuery.copyWith(
                  viewInsets: const EdgeInsets.only(bottom: 300),
                ),
                child: const PasswordLoginPage(query: 'misskey.tld'),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PasswordLoginPage), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
