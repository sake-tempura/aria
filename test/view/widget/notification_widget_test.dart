import 'package:aria/model/account.dart';
import 'package:aria/model/account_settings.dart';
import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/account_settings_notifier_provider.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/api/meta_notifier_provider.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/provider/server_url_notifier_provider.dart';
import 'package:aria/view/widget/image_widget.dart';
import 'package:aria/view/widget/notification_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../test_util/dummy_me_detailed.dart';

Future<void> setupWidget(
  WidgetTester tester, {
  required INotificationsResponse notification,
  MetaResponse meta = const MetaResponse(),
}) async {
  const account = Account(host: 'misskey.tld', username: 'testuser');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        iNotifierProvider(account).overrideWithBuild((_, _) => dummyMeDetailed),
        accountSettingsNotifierProvider(account)
            .overrideWithValue(const AccountSettings()),
        generalSettingsNotifierProvider.overrideWithValue(
          const GeneralSettings(),
        ),
        metaNotifierProvider(account.host).overrideWithBuild((_, _) => meta),
        serverUrlNotifierProvider(account.host)
            .overrideWithValue(Uri.https(account.host)),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: NotificationWidget(
            account: account,
            notification: notification,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('app notification uses the server icon fallback', (tester) async {
    final notification = INotificationsResponse(
      id: 'notification',
      createdAt: DateTime(2024),
      type: NotificationType.app,
      header: 'header',
      body: 'body',
    );
    await setupWidget(
      tester,
      notification: notification,
      meta: MetaResponse(iconUrl: Uri.https('misskey.tld', 'icon.png')),
    );

    final images = tester.widgetList<ImageWidget>(find.byType(ImageWidget));
    expect(
      images.map((image) => image.url),
      contains('https://misskey.tld/icon.png'),
    );
  });

  testWidgets('app notification prefers its explicit icon', (tester) async {
    final notification = INotificationsResponse(
      id: 'notification',
      createdAt: DateTime(2024),
      type: NotificationType.app,
      header: 'header',
      body: 'body',
      icon: Uri.https('misskey.tld', 'app.png'),
    );
    await setupWidget(
      tester,
      notification: notification,
      meta: MetaResponse(iconUrl: Uri.https('misskey.tld', 'icon.png')),
    );

    final images = tester.widgetList<ImageWidget>(find.byType(ImageWidget));
    expect(
      images.map((image) => image.url),
      contains('https://misskey.tld/app.png'),
    );
    expect(
      images.map((image) => image.url),
      isNot(contains('https://misskey.tld/icon.png')),
    );
  });

  testWidgets('test notification uses the server icon fallback', (
    tester,
  ) async {
    final notification = INotificationsResponse(
      id: 'notification',
      createdAt: DateTime(2024),
      type: NotificationType.test,
    );
    await setupWidget(
      tester,
      notification: notification,
      meta: MetaResponse(iconUrl: Uri.https('misskey.tld', 'icon.png')),
    );

    final images = tester.widgetList<ImageWidget>(find.byType(ImageWidget));
    expect(
      images.map((image) => image.url),
      contains('https://misskey.tld/icon.png'),
    );
  });
}
