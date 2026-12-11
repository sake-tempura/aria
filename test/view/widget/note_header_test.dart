import 'package:aria/model/account.dart';
import 'package:aria/model/account_settings.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/account_settings_notifier_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/view/widget/note_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../test_util/dummy_note.dart';

Future<void> setupWidget(
  WidgetTester tester, {
  required bool hasDeleteAt,
}) async {
  const account = Account(host: 'misskey.tld');
  final note = dummyNote.copyWith(
    deleteAt: hasDeleteAt ? DateTime(2030) : null,
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountSettingsNotifierProvider(account)
            .overrideWithValue(const AccountSettings()),
        generalSettingsNotifierProvider.overrideWithValue(
          const GeneralSettings(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: NoteHeader(account: account, note: note),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('should show an expiration icon when deleteAt is set', (
    tester,
  ) async {
    await setupWidget(tester, hasDeleteAt: true);

    expect(find.byIcon(Icons.auto_delete), findsOneWidget);
  });

  testWidgets('should not show an expiration icon when deleteAt is absent', (
    tester,
  ) async {
    await setupWidget(tester, hasDeleteAt: false);

    expect(find.byIcon(Icons.auto_delete), findsNothing);
  });
}
