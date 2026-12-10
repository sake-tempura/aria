import 'package:aria/i18n/strings.g.dart';
import 'package:aria/model/account.dart';
import 'package:aria/provider/api/misskey_provider.dart';
import 'package:aria/view/widget/post_delivery_targets_sheet.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

const account = Account(host: 'misskey.tld', username: 'testuser');

Future<void> setupWidget(
  WidgetTester tester, {
  NoteDeliveryTargets? initialValue,
}) async {
  final dio = Dio()
    ..interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            data: {
              'servers': [
                {'host': 'alpha.example', 'followersCount': 2, 'name': 'Alpha'},
                {'host': 'beta.example', 'followersCount': 3, 'name': 'Beta'},
              ],
            },
          ),
        ),
      ),
    );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        misskeyProvider(account).overrideWithValue(
          Misskey(serverUrl: Uri.https(account.host), dio: dio),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: PostDeliveryTargetsSheet(
            account: account,
            initialValue: initialValue,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('filters follower servers by query', (tester) async {
    await setupWidget(tester);

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'alpha');
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsNothing);
  });

  testWidgets('requires at least one host in include mode', (tester) async {
    await setupWidget(tester);

    final saveButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, t.misskey.save),
    );
    expect(saveButton.onPressed, isNull);
    expect(find.text(t.aria.deliveryTargetIncludeEmptyWarning), findsOne);
  });

  testWidgets('clears selected hosts when switching back to include', (
    tester,
  ) async {
    await setupWidget(
      tester,
      initialValue: const NoteDeliveryTargets(
        mode: NoteDeliveryTargetMode.include,
        hosts: ['alpha.example'],
      ),
    );

    CheckboxListTile checkbox() => tester.widget<CheckboxListTile>(
      find.widgetWithText(CheckboxListTile, 'Alpha'),
    );
    expect(checkbox().value, isTrue);

    await tester.tap(find.text(t.aria.deliveryTargetExclude));
    await tester.pumpAndSettle();
    expect(checkbox().value, isTrue);

    await tester.tap(find.text(t.aria.deliveryTargetInclude));
    await tester.pumpAndSettle();
    expect(checkbox().value, isFalse);
  });
}
