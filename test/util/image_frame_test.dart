import 'dart:typed_data';

import 'package:aria/model/image_frame.dart';
import 'package:aria/util/edit_image.dart';
import 'package:aria/util/image_frame.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

Uint8List testPng() {
  final image = img.Image(width: 120, height: 80);
  img.fill(image, color: img.ColorRgb8(255, 0, 0));
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  test('interpolates template variables', () {
    final variables = imageFrameTemplateVariables(
      imageData: testPng(),
      caption: 'caption text',
      filename: 'photo.jpg',
    );

    expect(
      interpolateImageFrameTemplate(
        '{filename} {filename_without_ext} {caption} {year}/{0month}/{0day}',
        variables,
      ),
      'photo.jpg photo caption text 2012/03/04',
    );
    expect(variables['camera_model'], 'Example camera');
    expect(variables['camera_s'], '1/234');
  });

  test('reads camera template values from jpeg exif', () {
    final image = img.Image(width: 4, height: 4);
    image.exif.imageIfd['Model'] = 'Test Camera';
    image.exif.exifIfd['LensModel'] = 'Test Lens';
    image.exif.exifIfd['DateTimeOriginal'] = '2024:01:02 03:04:05';
    image.exif.exifIfd['FocalLength'] = img.IfdValueRational(50, 1);
    image.exif.exifIfd['FocalLengthIn35mmFilm'] = img.IfdValueRational(75, 1);
    image.exif.exifIfd['FNumber'] = [18, 10];
    image.exif.exifIfd['ExposureTime'] = [1, 250];
    image.exif.exifIfd['ISOSpeed'] = 400;
    final jpg = Uint8List.fromList(img.encodeJpg(image));

    final variables = imageFrameTemplateVariables(
      imageData: jpg,
      filename: 'exif.jpg',
    );

    expect(variables['year'], '2024');
    expect(variables['month'], '1');
    expect(variables['0month'], '01');
    expect(variables['day'], '2');
    expect(variables['0day'], '02');
    expect(variables['camera_model'], 'Test Camera');
    expect(variables['camera_lens_model'], 'Test Lens');
    expect(variables['camera_mm'], '50');
    expect(variables['camera_mm_35'], '75');
    expect(variables['camera_f'], '1.8');
    expect(variables['camera_s'], '1/250');
    expect(variables['camera_iso'], '400');
  });

  test('computes frame layout like Tempura', () {
    final layout = imageFrameLayout(
      imageWidth: 1200,
      imageHeight: 800,
      params: const ImageFrameParams(),
    );

    expect(layout.paddingLeft, 40);
    expect(layout.paddingRight, 40);
    expect(layout.paddingTop, 40);
    expect(layout.paddingBottom, 160);
    expect(layout.width, 1280);
    expect(layout.height, 1000);
  });

  test('renders a framed png', () async {
    final rendered = await renderImageFrame(
      imageData: testPng(),
      params: const ImageFrameParams(),
      filename: 'photo.jpg',
    );

    expect(rendered, isNotNull);
    final decoded = img.decodePng(rendered!);
    expect(decoded, isNotNull);
    expect(decoded!.width, 128);
    expect(decoded.height, 100);
    expect(decoded.getPixel(0, 0).r, 255);
    expect(decoded.getPixel(4, 4).r, 255);
    expect(decoded.getPixel(4, 4).g, 0);
  });

  test('border radius clips outer corners transparently', () async {
    final rendered = await renderImageFrame(
      imageData: testPng(),
      params: const ImageFrameParams(
        borderRadius: 0.2,
        labelBottom: ImageFrameLabelParams(),
      ),
    );

    final decoded = img.decodePng(rendered!)!;
    expect(decoded.getPixel(0, 0).a, 0);
    expect(decoded.getPixel(decoded.width ~/ 2, decoded.height ~/ 2).a, 255);
  });

  test('draws QR code into enabled labels', () async {
    final qr = await generateProfileQrImage(
      data: 'https://example.com/users/test',
      color: const Color(0xff000000),
    );
    final rendered = await renderImageFrame(
      imageData: testPng(),
      params: const ImageFrameParams(
        borderThickness: 0,
        labelBottom: ImageFrameLabelParams(enabled: true, withQrCode: true),
      ),
      qrImage: qr,
    );

    final decoded = img.decodePng(rendered!)!;
    var darkPixels = 0;
    for (var y = 80; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        if (decoded.getPixel(x, y).r < 128) darkPixels++;
      }
    }
    expect(darkPixels, greaterThan(0));
  });

  test('preserves semi-transparent source pixels when compositing', () async {
    final image = img.Image(width: 10, height: 10, numChannels: 4);
    img.fill(image, color: img.ColorRgba8(255, 0, 0, 128));
    final rendered = await renderImageFrame(
      imageData: Uint8List.fromList(img.encodePng(image)),
      params: const ImageFrameParams(labelBottom: ImageFrameLabelParams()),
    );

    final decoded = img.decodePng(rendered!);
    final pixel = decoded!.getPixel(1, 1);
    expect(pixel.r, 255);
    expect(pixel.g, closeTo(127, 2));
    expect(pixel.b, closeTo(127, 2));
    expect(pixel.a, 255);
  });

  test('centers label text when centered is enabled', () async {
    final image = img.Image(width: 600, height: 400);
    img.fill(image, color: img.ColorRgb8(255, 0, 0));
    final source = Uint8List.fromList(img.encodePng(image));

    Future<double> renderTextCenterX({required bool centered}) async {
      final rendered = await renderImageFrame(
        imageData: source,
        params: ImageFrameParams(
          borderThickness: 0,
          labelBottom: ImageFrameLabelParams(
            enabled: true,
            textBig: 'CENTER',
            centered: centered,
          ),
        ),
      );
      final decoded = img.decodePng(rendered!)!;
      var weightedX = 0.0;
      var count = 0;
      for (var y = 400; y < decoded.height; y++) {
        for (var x = 0; x < decoded.width; x++) {
          final pixel = decoded.getPixel(x, y);
          if (pixel.r < 100 && pixel.g < 100 && pixel.b < 100) {
            weightedX += x;
            count++;
          }
        }
      }
      expect(count, greaterThan(0));
      return weightedX / count;
    }

    final centeredX = await renderTextCenterX(centered: true);
    final leftX = await renderTextCenterX(centered: false);

    expect(centeredX, closeTo(300, 20));
    expect(leftX, lessThan(150));
    expect(centeredX, greaterThan(leftX));
  });

  test('creates Tempura-style edited png filename', () {
    expect(editedImageFileName('photo.jpg'), 'photo-edited.png');
    expect(editedImageFileName('photo'), 'photo-edited.png');
    expect(canEditUploadImageType('image/jpeg'), isTrue);
    expect(canEditUploadImageType('image/png'), isTrue);
    expect(canEditUploadImageType('image/webp'), isTrue);
    expect(canEditUploadImageType('image/gif'), isFalse);
    expect(canEditUploadImageType('image/svg+xml'), isFalse);
  });
}
