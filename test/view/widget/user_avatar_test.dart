import 'package:aria/model/account.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/api/meta_notifier_provider.dart';
import 'package:aria/provider/api/tempura_mutes_notifier_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/view/widget/avatar_decorations.dart';
import 'package:aria/view/widget/cat_avatar.dart';
import 'package:aria/view/widget/image_widget.dart';
import 'package:aria/view/widget/online_indicator.dart';
import 'package:aria/view/widget/user_avatar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/fake_shared_preferences.dart';

const account = Account(host: 'misskey.tld');

UserDetailedNotMeWithRelations createMutedUser({
  bool isCat = false,
  bool isMuted = true,
}) {
  return UserDetailedNotMeWithRelations(
    id: 'user1',
    username: 'username',
    name: 'Display Name',
    avatarUrl: Uri.https('example.com', '/avatar.png'),
    avatarBlurhash: 'LGF5]+Yk^6#M@-5c,1J5@[or[Q6.',
    isBot: false,
    isCat: isCat,
    onlineStatus: OnlineStatus.online,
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
    isMuted: isMuted,
  );
}

Future<void> setupWidget(
  WidgetTester tester, {
  required User user,
  GeneralSettings generalSettings = const GeneralSettings(),
  bool showOnlineIndicator = false,
  List<UserAvatarDecoration>? decorations,
  bool forceShowDecoration = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(FakeSharedPreferences({})),
        generalSettingsNotifierProvider.overrideWithValue(generalSettings),
        metaNotifierProvider(account.host).overrideWithBuild(
          (_, _) => MetaResponse(
            iconUrl: Uri.https('files.misskey.tld', '/icon.png'),
          ),
        ),
        avatarDecorationMutedUserIdsProvider(account)
            .overrideWithValue(const AsyncData(<String>{})),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: UserAvatar(
            account: account,
            user: user,
            size: 40.0,
            showOnlineIndicator: showOnlineIndicator,
            decorations: decorations,
            forceShowDecoration: forceShowDecoration,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('replaces muted user avatar with server icon', (tester) async {
    await setupWidget(
      tester,
      user: createMutedUser(isCat: true),
      showOnlineIndicator: true,
    );

    final image = tester.widget<ImageWidget>(find.byType(ImageWidget).first);
    expect(image.url, 'https://files.misskey.tld/icon.png');
    expect(image.blurHash, isNull);
    expect(find.byType(CatAvatar), findsNothing);
    expect(find.byType(OnlineIndicator), findsNothing);
  });

  testWidgets('renders showBehind decoration below avatar', (tester) async {
    await setupWidget(
      tester,
      user: createMutedUser(isMuted: false),
      decorations: const [
        UserAvatarDecoration(
          id: 'deco1',
          url: 'https://example.com/deco.png',
          showBehind: true,
        ),
      ],
      forceShowDecoration: true,
    );

    final stack = tester.widget<Stack>(
      find
          .descendant(of: find.byType(InkWell), matching: find.byType(Stack))
          .first,
    );
    expect(stack.children[0], isA<AvatarDecorations>());
    expect(stack.children[1], isA<ClipRRect>());
  });

  testWidgets('keeps showBehind false decoration above avatar', (tester) async {
    await setupWidget(
      tester,
      user: createMutedUser(isMuted: false),
      decorations: const [
        UserAvatarDecoration(
          id: 'deco1',
          url: 'https://example.com/deco.png',
          showBehind: false,
        ),
      ],
      forceShowDecoration: true,
    );

    final stack = tester.widget<Stack>(
      find
          .descendant(of: find.byType(InkWell), matching: find.byType(Stack))
          .first,
    );
    expect(stack.children[0], isA<ClipRRect>());
    expect(stack.children[1], isA<AvatarDecorations>());
  });

  testWidgets('keeps legacy showBelow decoration below avatar', (tester) async {
    await setupWidget(
      tester,
      user: createMutedUser(isMuted: false),
      decorations: const [
        UserAvatarDecoration(
          id: 'deco1',
          url: 'https://example.com/deco.png',
          showBelow: true,
        ),
      ],
      forceShowDecoration: true,
    );

    final stack = tester.widget<Stack>(
      find
          .descendant(of: find.byType(InkWell), matching: find.byType(Stack))
          .first,
    );
    expect(stack.children[0], isA<AvatarDecorations>());
    expect(stack.children[1], isA<ClipRRect>());
  });

  testWidgets('keeps muted user avatar when anonymization is disabled', (
    tester,
  ) async {
    await setupWidget(
      tester,
      user: createMutedUser(),
      generalSettings: const GeneralSettings(anonymizeMutedUsers: false),
    );

    final image = tester.widget<ImageWidget>(find.byType(ImageWidget).first);
    expect(image.url, 'https://example.com/avatar.png');
    expect(image.blurHash, isNotNull);
  });
}
