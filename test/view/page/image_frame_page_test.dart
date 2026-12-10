import 'dart:typed_data';

import 'package:aria/model/account.dart';
import 'package:aria/provider/api/i_notifier_provider.dart';
import 'package:aria/provider/shared_preferences_provider.dart';
import 'package:aria/view/page/image_frame_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../../test_util/fake_shared_preferences.dart';

const account = Account(host: 'misskey.tld', username: 'testuser');

void main() {
  testWidgets('renders frame editor preview and controls', (tester) async {
    final image = img.Image(width: 120, height: 80);
    img.fill(image, color: img.ColorRgb8(255, 0, 0));

    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(
              FakeSharedPreferences({}),
            ),
            iNotifierProvider(account).overrideWithBuild((_, _) => null),
          ],
          child: MaterialApp(
            home: ImageFramePage(
              account: account,
              args: ImageFramePageArgs(
                image: Uint8List.fromList(img.encodePng(image)),
                filename: 'photo.jpg',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();
    });

    expect(find.text('Edit frame'), findsOneWidget);
    expect(find.text('Background color'), findsOneWidget);
    expect(find.text('Text color'), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
