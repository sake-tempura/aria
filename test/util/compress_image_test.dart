import 'dart:math';

import 'package:aria/model/image_compression_level.dart';
import 'package:aria/util/compress_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List createNoiseJpeg({int width = 3000, int height = 1800}) {
  final image = img.Image(width: width, height: height);
  final random = Random(0);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgb(
        x,
        y,
        random.nextInt(256),
        random.nextInt(256),
        random.nextInt(256),
      );
    }
  }
  return Uint8List.fromList(img.encodeJpg(image));
}

Uint8List createAnimatedPng() {
  final first = img.Image(width: 32, height: 32);
  final second = img.Image(width: 32, height: 32);
  img.fill(first, color: img.ColorRgb8(255, 0, 0));
  img.fill(second, color: img.ColorRgb8(0, 0, 255));
  final encoder = img.PngEncoder();
  encoder.start(2);
  encoder.addFrame(first);
  encoder.addFrame(second);
  return Uint8List.fromList(encoder.finish()!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.linux);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('resizes jpeg according to compression levels', () async {
    final source = createNoiseJpeg();

    for (final (level, expectedWidth) in [
      (ImageCompressionLevel.low, 2000),
      (ImageCompressionLevel.medium, 1500),
      (ImageCompressionLevel.high, 1125),
    ]) {
      final compressed = await compressImage(
        source,
        'image/jpeg',
        level: level,
      );

      expect(compressed, isNotNull, reason: level.name);
      expect(compressed!.extension, '.webp');
      final decoded = img.decodeWebP(compressed.data)!;
      expect(decoded.width, expectedWidth);
      expect(decoded.height, (1800 * expectedWidth / 3000).round());
    }
  });

  test('does not compress when level is none', () async {
    final compressed = await compressImage(
      createNoiseJpeg(width: 100, height: 100),
      'image/jpeg',
      level: ImageCompressionLevel.none,
    );

    expect(compressed, isNull);
  });

  test('does not compress animated images', () async {
    final compressed = await compressImage(
      createAnimatedPng(),
      'image/png',
      level: ImageCompressionLevel.high,
    );

    expect(compressed, isNull);
  });

  test('replaces only the final file extension', () {
    expect(replaceImageFileExtension('photo.jpg', '.webp'), 'photo.webp');
    expect(
      replaceImageFileExtension('archive.tar.gz', '.png'),
      'archive.tar.png',
    );
    expect(
      replaceImageFileExtension('no-extension', '.jpg'),
      'no-extension.jpg',
    );
  });
}
