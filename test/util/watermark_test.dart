import 'dart:typed_data';

import 'package:aria/model/account_settings.dart';
import 'package:aria/model/watermark.dart';
import 'package:aria/util/watermark.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List testPng({int width = 160, int height = 100}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(255, 0, 0));
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  test('serializes Tempura-style watermark layers', () {
    const layer = WatermarkLayer(
      id: 'layer-id',
      type: WatermarkLayerType.text,
      text: '(c) @test',
      alignX: WatermarkAlignX.left,
      alignY: WatermarkAlignY.top,
      margin: 0.02,
      scale: 0.4,
      angle: 0.25,
      opacity: 0.5,
      repeat: true,
      noBoundingBoxExpansion: true,
    );

    final json = layer.toJson();
    expect(json['type'], 'text');
    expect(json['align'], {'x': 'left', 'y': 'top', 'margin': 0.02});
    expect(json['scale'], 0.4);
    expect(json['repeat'], isTrue);
    expect(json['noBoundingBoxExpansion'], isTrue);

    final decoded = WatermarkLayer.fromJson(json);
    expect(decoded, layer);
  });

  test('serializes pattern colors and type-specific fields', () {
    const stripe = WatermarkLayer(
      id: 'stripe',
      type: WatermarkLayerType.stripe,
      angle: 0.5,
      opacity: 0.6,
      frequency: 12,
      threshold: 0.2,
      colorR: 0.25,
      colorG: 0.5,
      colorB: 0.75,
    );
    final decoded = WatermarkLayer.fromJson(stripe.toJson());
    expect(decoded, stripe);
    expect(stripe.toJson()['color'], [0.25, 0.5, 0.75]);

    const polkadot = WatermarkLayer(
      id: 'polkadot',
      type: WatermarkLayerType.polkadot,
      majorRadius: 0.2,
      majorOpacity: 0.7,
      minorDivisions: 3,
      minorRadius: 0.3,
      minorOpacity: 0.4,
    );
    expect(WatermarkLayer.fromJson(polkadot.toJson()), polkadot);
  });

  test('copyWith can clear nullable image fields', () {
    const layer = WatermarkLayer(
      id: 'image',
      type: WatermarkLayerType.image,
      imageId: 'drive-id',
      imageUrl: 'https://example.com/image.png',
    );

    final cleared = layer.copyWith(imageId: null, imageUrl: null);
    expect(cleared.imageId, isNull);
    expect(cleared.imageUrl, isNull);
    final changed = layer.copyWith(imageUrl: 'https://example.com/other.png');
    expect(changed.imageId, 'drive-id');
    expect(changed.imageUrl, 'https://example.com/other.png');
  });

  test('account settings roundtrip preserves watermark presets', () {
    const preset = WatermarkPreset(
      id: 'preset-id',
      name: 'preset',
      layers: [WatermarkLayer(id: 'layer-id', type: WatermarkLayerType.qr)],
    );
    const settings = AccountSettings(
      watermarkPresets: [preset],
      defaultWatermarkPresetId: 'preset-id',
    );

    final decoded = AccountSettings.fromJson(settings.toJson());
    expect(decoded.watermarkPresets, [preset]);
    expect(decoded.defaultWatermarkPresetId, 'preset-id');
  });

  test('renders text watermark as a png', () async {
    final rendered = await renderWatermarkImage(
      imageData: testPng(),
      layers: [WatermarkLayer.text('text', 'test')],
    );

    expect(rendered, isNotNull);
    final decoded = img.decodePng(rendered!);
    expect(decoded, isNotNull);
    expect(decoded!.width, 160);
    expect(decoded.height, 100);
    var watermarkedPixels = 0;
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final pixel = decoded.getPixel(x, y);
        if (pixel.g > 0 || pixel.b > 0) watermarkedPixels++;
      }
    }
    expect(watermarkedPixels, greaterThan(0));
  });

  test('renders stripe pattern over the image', () async {
    final rendered = await renderWatermarkImage(
      imageData: testPng(),
      layers: [
        const WatermarkLayer(
          id: 'stripe',
          type: WatermarkLayerType.stripe,
          angle: 0,
          opacity: 1,
          frequency: 4,
          threshold: 0.5,
        ),
      ],
    );

    final decoded = img.decodePng(rendered!)!;
    var watermarkedPixels = 0;
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final pixel = decoded.getPixel(x, y);
        if (pixel.g > 200 && pixel.b > 200) watermarkedPixels++;
      }
    }
    expect(watermarkedPixels, greaterThan(100));
  });

  test('renders qr watermark using fallback account url', () async {
    final rendered = await renderWatermarkImage(
      imageData: testPng(),
      layers: [WatermarkLayer.qr('qr')],
      qrDataFallback: 'https://example.com/users/test',
    );

    expect(rendered, isNotNull);
    final decoded = img.decodePng(rendered!)!;
    var darkPixels = 0;
    var whitePixels = 0;
    for (var y = 60; y < decoded.height; y++) {
      for (var x = 100; x < decoded.width; x++) {
        final pixel = decoded.getPixel(x, y);
        if (pixel.r < 80 && pixel.g < 80 && pixel.b < 80) darkPixels++;
        if (pixel.r > 200 && pixel.g > 200 && pixel.b > 200) whitePixels++;
      }
    }
    expect(darkPixels, greaterThan(0));
    expect(whitePixels, greaterThan(0));
  });
}
