import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/api/avatar_decorations_provider.dart';
import 'package:aria/provider/api/endpoints_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/meta_notifier_provider.dart';
import 'package:aria/provider/api/tempura_mutes_notifier_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/view/page/avatar_decorations_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/dummy_me_detailed.dart';
import '../../test_util/fake_shared_preferences.dart';

const account = Account(host: 'misskey.tld', username: 'testuser');

void main() {
  testWidgets('filters and labels remote avatar decorations', (tester) async {
    final decorations = [
      GetAvatarDecorationsResponse(
        id: 'local1',
        name: 'local decoration',
        url: Uri.parse('https://example.com/local.png'),
      ),
      GetAvatarDecorationsResponse(
        id: 'remote1',
        name: 'remote decoration',
        url: Uri.parse('https://example.com/remote.png'),
        host: 'remote.example',
        isRemote: true,
      ),
    ];
    final me = dummyMeDetailed.copyWith(
      policies: const UserPolicies(canUseRemoteIconDecorations: true),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(
            FakeSharedPreferences({}),
          ),
          generalSettingsNotifierProvider.overrideWithValue(
            const GeneralSettings(),
          ),
          metaNotifierProvider(account.host)
              .overrideWithBuild((_, _) => const MetaResponse()),
          avatarDecorationMutedUserIdsProvider(account)
              .overrideWithValue(const AsyncData(<String>{})),
          avatarDecorationsProvider(account).overrideWith((ref) => decorations),
          endpointsNotifierProvider(account.host)
              .overrideWithBuild((_, _) => ['search-avatar-decorations']),
          iNotifierProvider(account).overrideWithBuild((_, _) => me),
        ],
        child: const MaterialApp(home: AvatarDecorationsPage(account: account)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('local decoration'), findsOneWidget);
    expect(find.text('remote decoration'), findsOneWidget);
    expect(find.text('Remote'), findsWidgets);

    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<Origin>),
        matching: find.text('Remote'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('local decoration'), findsNothing);
    expect(find.text('remote decoration'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(SegmentedButton<Origin>),
        matching: find.text('Local'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('local decoration'), findsOneWidget);
    expect(find.text('remote decoration'), findsNothing);
  });
}
