import 'dart:convert';
import 'dart:io';

import 'package:aria/model/general_settings.dart';
import 'package:aria/provider/general_settings_notifier_provider.dart';
import 'package:aria/view/dialog/image_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

Future<File> createTestImage() async {
  final file = File('${Directory.systemTemp.path}/aria_image_dialog_test.png');
  file.writeAsBytesSync(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    ),
  );
  return file;
}

Future<void> pumpImageDialog(
  WidgetTester tester, {
  required bool reduceAnimation,
  required File file,
  bool platformDisableAnimations = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        generalSettingsNotifierProvider.overrideWithValue(
          GeneralSettings(reduceAnimation: reduceAnimation),
        ),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: platformDisableAnimations),
            child: ImageDialog(file: file),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('image dialog keeps animations enabled by default', (
    tester,
  ) async {
    final file = await createTestImage();
    await pumpImageDialog(tester, reduceAnimation: false, file: file);

    final context = tester.element(find.byType(PhotoView));
    expect(MediaQuery.of(context).disableAnimations, isFalse);
  });

  testWidgets('image dialog disables animations when reduceAnimation is set', (
    tester,
  ) async {
    final file = await createTestImage();
    await pumpImageDialog(tester, reduceAnimation: true, file: file);

    final context = tester.element(find.byType(PhotoView));
    expect(MediaQuery.of(context).disableAnimations, isTrue);
  });

  testWidgets('image dialog preserves platform disableAnimations', (
    tester,
  ) async {
    final file = await createTestImage();
    await pumpImageDialog(
      tester,
      reduceAnimation: false,
      platformDisableAnimations: true,
      file: file,
    );

    final context = tester.element(find.byType(PhotoView));
    expect(MediaQuery.of(context).disableAnimations, isTrue);
  });
}
