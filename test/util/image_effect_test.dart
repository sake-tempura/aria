import 'dart:typed_data';

import 'package:aria/model/image_effect.dart';
import 'package:aria/util/image_effect.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List testPng({int width = 4}) {
  final image = img.Image(width: width, height: 4);
  img.fill(image, color: img.ColorRgb8(255, 0, 0));
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List stripedTestPng({int width = 100}) {
  final image = img.Image(width: width, height: 100);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (x.isEven) {
        image.setPixelRgb(x, y, 255, 0, 0);
      } else {
        image.setPixelRgb(x, y, 0, 0, 255);
      }
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('matches seedrandom ARC4 output', () {
    final random = ImageEffectRandom('100');
    final expected = [
      0.6781078499227314,
      0.35155301939509676,
      0.7047891563316503,
      0.09944631557046145,
    ];
    for (final value in expected) {
      expect(random.next(), closeTo(value, 0.000000000000001));
    }
  });

  test('creates Tempura default parameters', () {
    final checker = defaultImageEffectParams(.checker);
    expect(checker['angle'], 0.0);
    expect(checker['scale'], 3.0);
    expect(checker['opacity'], 0.5);
    expect(checker['color'], [1.0, 1.0, 1.0]);

    final blur = defaultImageEffectParams(.blur);
    expect(blur['scaleX'], 0.5);
    expect(blur['scaleY'], 0.5);
    expect(blur['radius'], 0.15);
    expect(
      identical(checker['color'], defaultImageEffectParams(.checker)['color']),
      isFalse,
    );
  });

  test('creates upstream grayscale strength default', () {
    final grayscale = defaultImageEffectParams(.grayscale);
    expect(grayscale['strength'], 1.0);
  });

  test('renders grayscale with configurable strength', () async {
    Future<img.Image> render(double? strength) async {
      final params = strength == null
          ? <String, Object?>{}
          : {'strength': strength};
      final rendered = await renderEffectedImage(
        imageData: testPng(),
        layers: [
          ImageEffectLayer(id: 'layer', type: .grayscale, params: params),
        ],
      );
      return img.decodePng(rendered!)!;
    }

    final full = await render(null);
    final fullPixel = full.getPixel(1, 1);
    expect(fullPixel.r, fullPixel.g);
    expect(fullPixel.g, fullPixel.b);

    final none = await render(0);
    final nonePixel = none.getPixel(1, 1);
    expect(nonePixel.r, greaterThan(200));
    expect(nonePixel.g, lessThan(10));
    expect(nonePixel.b, lessThan(10));
  });

  test('renders vignette darker toward corners', () async {
    final image = img.Image(width: 32, height: 32);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    final rendered = await renderEffectedImage(
      imageData: Uint8List.fromList(img.encodePng(image)),
      layers: [createImageEffectLayer('layer', .vignette)],
    );

    final decoded = img.decodePng(rendered!)!;
    final center = decoded.getPixel(16, 16);
    final corner = decoded.getPixel(0, 0);
    expect(corner.r, lessThan(center.r));
  });

  test('renders invert effect to png', () async {
    final rendered = await renderEffectedImage(
      imageData: testPng(),
      layers: [createImageEffectLayer('layer', .invert)],
    );

    expect(rendered, isNotNull);
    final decoded = img.decodePng(rendered!);
    expect(decoded, isNotNull);
    final pixel = decoded!.getPixel(1, 1);
    expect(pixel.r, lessThan(10));
    expect(pixel.g, greaterThan(245));
    expect(pixel.b, greaterThan(245));
  });

  test('renders every effect type', () async {
    for (final type in ImageEffectType.values) {
      final rendered = await renderEffectedImage(
        imageData: testPng(width: 8),
        layers: [createImageEffectLayer('layer', type)],
      );
      expect(img.decodePng(rendered!), isNotNull, reason: type.name);
    }
  });

  test('renders tearing deterministically from seed', () async {
    Future<Uint8List> render(int seed) async {
      final params = defaultImageEffectParams(.tearing);
      params['seed'] = seed;
      return (await renderEffectedImage(
        imageData: stripedTestPng(),
        layers: [ImageEffectLayer(id: 'layer', type: .tearing, params: params)],
      ))!;
    }

    final first = await render(100);
    final second = await render(100);
    final differentSeed = await render(101);

    final firstPixels = img.decodePng(first)!.getBytes();
    final secondPixels = img.decodePng(second)!.getBytes();
    final differentPixels = img.decodePng(differentSeed)!.getBytes();
    expect(firstPixels, secondPixels);
    expect(firstPixels, isNot(differentPixels));
  });

  test('chains effects in layer order', () async {
    Future<List<int>> renderWhiteColumns(List<ImageEffectType> types) async {
      final fillParams = defaultImageEffectParams(.fill);
      fillParams['offsetX'] = 0.5;
      fillParams['scaleX'] = 0.25;
      fillParams['scaleY'] = 1.0;
      final rendered = await renderEffectedImage(
        imageData: testPng(width: 100),
        layers: [
          for (var i = 0; i < types.length; i++)
            ImageEffectLayer(
              id: 'layer$i',
              type: types[i],
              params: types[i] == .fill
                  ? fillParams
                  : defaultImageEffectParams(types[i]),
            ),
        ],
      );
      final decoded = img.decodePng(rendered!)!;
      return [
        for (var x = 0; x < decoded.width; x++)
          decoded.getPixel(x, 1).g.toInt(),
      ];
    }

    final fillThenMirror = await renderWhiteColumns([.fill, .mirror]);
    final mirrorThenFill = await renderWhiteColumns([.mirror, .fill]);

    expect(fillThenMirror, isNot(mirrorThenFill));
  });

  test('preserves image orientation', () async {
    final image = img.Image(width: 2, height: 2);
    image.setPixelRgb(0, 0, 255, 0, 0);
    image.setPixelRgb(1, 0, 255, 0, 0);
    image.setPixelRgb(0, 1, 0, 0, 255);
    image.setPixelRgb(1, 1, 0, 0, 255);
    final rendered = await renderEffectedImage(
      imageData: Uint8List.fromList(img.encodePng(image)),
      layers: [createImageEffectLayer('layer', .invert)],
    );

    final decoded = img.decodePng(rendered!)!;
    final top = decoded.getPixel(0, 0);
    final bottom = decoded.getPixel(0, 1);
    expect(top.r, lessThan(10));
    expect(top.g, greaterThan(245));
    expect(top.b, greaterThan(245));
    expect(bottom.r, greaterThan(245));
    expect(bottom.g, greaterThan(245));
    expect(bottom.b, lessThan(10));
  });
}
