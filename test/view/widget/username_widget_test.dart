import 'package:aria/i18n/strings.g.dart';
import 'package:aria/model/account.dart';
import 'package:aria/model/account_settings.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/account_settings_notifier_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/view/widget/username_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

Future<void> setupWidget(
  WidgetTester tester, {
  required User user,
  GeneralSettings generalSettings = const GeneralSettings(),
}) async {
  const account = Account(host: 'misskey.tld');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        accountSettingsNotifierProvider(account)
            .overrideWithValue(const AccountSettings()),
        generalSettingsNotifierProvider.overrideWithValue(generalSettings),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: UsernameWidget(account: account, user: user),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const user = UserLite(
    id: 'user1',
    username: 'username',
    name: 'Display Name',
  );

  testWidgets('should show the original display name by default', (
    tester,
  ) async {
    await setupWidget(tester, user: user);

    expect(find.text('Display Name'), findsOne);
  });

  testWidgets('should show a nickname when enabled', (tester) async {
    await setupWidget(
      tester,
      user: user,
      generalSettings: const GeneralSettings(
        nicknameMap: {'misskey.tld/user1': 'Nickname'},
      ),
    );

    expect(find.text('Nickname'), findsOne);
    expect(find.text('Display Name'), findsNothing);
  });

  testWidgets('should not show a nickname when disabled', (tester) async {
    await setupWidget(
      tester,
      user: user,
      generalSettings: const GeneralSettings(
        nicknameEnabled: false,
        nicknameMap: {'misskey.tld/user1': 'Nickname'},
      ),
    );

    expect(find.text('Display Name'), findsOne);
    expect(find.text('Nickname'), findsNothing);
  });

  testWidgets('should anonymize a muted user', (tester) async {
    final mutedUser = UserDetailedNotMeWithRelations(
      id: 'user1',
      username: 'username',
      name: 'Display Name',
      isBot: false,
      isCat: false,
      createdAt: DateTime(0),
      isLocked: false,
      isSilenced: false,
      isSuspended: false,
      followersCount: 0,
      followingCount: 0,
      notesCount: 0,
      isFollowing: false,
      isFollowed: false,
      hasPendingFollowRequestFromYou: false,
      hasPendingFollowRequestToYou: false,
      isBlocking: false,
      isBlocked: false,
      isMuted: true,
    );

    await setupWidget(tester, user: mutedUser);

    expect(find.text(t.misskey.mutedUsers), findsOne);
    expect(find.text('Display Name'), findsNothing);
  });

  testWidgets('should not anonymize a muted user when disabled', (
    tester,
  ) async {
    final mutedUser = UserDetailedNotMeWithRelations(
      id: 'user1',
      username: 'username',
      name: 'Display Name',
      isBot: false,
      isCat: false,
      createdAt: DateTime(0),
      isLocked: false,
      isSilenced: false,
      isSuspended: false,
      followersCount: 0,
      followingCount: 0,
      notesCount: 0,
      isFollowing: false,
      isFollowed: false,
      hasPendingFollowRequestFromYou: false,
      hasPendingFollowRequestToYou: false,
      isBlocking: false,
      isBlocked: false,
      isMuted: true,
    );

    await setupWidget(
      tester,
      user: mutedUser,
      generalSettings: const GeneralSettings(anonymizeMutedUsers: false),
    );

    expect(find.text('Display Name'), findsOne);
    expect(find.text(t.misskey.mutedUsers), findsNothing);
  });
}
