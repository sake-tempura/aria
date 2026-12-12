import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;
import 'package:pretty_qr_code/pretty_qr_code.dart';

import '../model/image_frame.dart';

class const ImageFrameLayout({
  required final int imageWidth,
  required final int imageHeight,
  required final int paddingLeft,
  required final int paddingRight,
  required final int paddingTop,
  required final int paddingBottom,
}) {
  int get width => imageWidth + paddingLeft + paddingRight;
  int get height => imageHeight + paddingTop + paddingBottom;
  Size get size => Size(width.toDouble(), height.toDouble());
}

double _signedPow(double value, double exponent) {
  return value.sign * pow(value.abs(), exponent).toDouble();
}

Path imageFrameSquirclePath(Rect rect, double radiusFactor) {
  final radius =
      0.5 * min(rect.width, rect.height) * radiusFactor.clamp(0.0, 1.0);
  if (radius <= 0) {
    return Path()..addRect(rect);
  }

  const segments = 12;
  void addCorner(
    Path path,
    Offset center,
    double startAngle,
    double endAngle, {
    required bool moveToStart,
  }) {
    for (var i = moveToStart ? 0 : 1; i <= segments; i++) {
      final angle = startAngle + (endAngle - startAngle) * i / segments;
      final x = center.dx + radius * _signedPow(cos(angle), 0.5);
      final y = center.dy + radius * _signedPow(sin(angle), 0.5);
      if (i == 0 && moveToStart) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
  }

  final path = Path();
  addCorner(
    path,
    rect.topLeft + Offset(radius, radius),
    pi,
    pi * 1.5,
    moveToStart: true,
  );
  path.lineTo(rect.right - radius, rect.top);
  addCorner(
    path,
    rect.topRight + Offset(-radius, radius),
    -pi / 2,
    0,
    moveToStart: false,
  );
  path.lineTo(rect.right, rect.bottom - radius);
  addCorner(
    path,
    rect.bottomRight + Offset(-radius, -radius),
    0,
    pi / 2,
    moveToStart: false,
  );
  path.lineTo(rect.left + radius, rect.bottom);
  addCorner(
    path,
    rect.bottomLeft + Offset(radius, -radius),
    pi / 2,
    pi,
    moveToStart: false,
  );
  path.close();
  return path;
}

ImageFrameLayout imageFrameLayout({
  required int imageWidth,
  required int imageHeight,
  required ImageFrameParams params,
}) {
  final border = (imageHeight * params.borderThickness).floor().clamp(
    0,
    1 << 30,
  );
  return ImageFrameLayout(
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    paddingLeft: border,
    paddingRight: border,
    paddingTop: params.labelTop.enabled
        ? (imageHeight * params.labelTop.padding).floor().clamp(0, 1 << 30)
        : border,
    paddingBottom: params.labelBottom.enabled
        ? (imageHeight * params.labelBottom.padding).floor().clamp(0, 1 << 30)
        : border,
  );
}

Future<ui.Image> uiImageFromPackageImage(img.Image image) async {
  final png = await compute(img.encodePng, image);
  final completer = Completer<ui.Image>();
  ui.decodeImageFromList(Uint8List.fromList(png), completer.complete);
  return await completer.future;
}

Future<ui.Image?> decodeFrameSourceImage(Uint8List data) async {
  final decoded = img.decodeImage(data);
  if (decoded == null) return null;
  return await uiImageFromPackageImage(img.bakeOrientation(decoded));
}

Future<ui.Image> generateProfileQrImage({
  required String data,
  required Color color,
  int size = 512,
  double quietZoneModules = 0,
}) {
  final qrImage = QrImage(
    QrCode(
      payload: QrPayload.fromString(data),
      errorCorrectLevel: QrErrorCorrectLevel.high,
    ),
  );
  return qrImage.toImage(
    size: size,
    decoration: PrettyQrDecoration(
      background: const Color(0x00000000),
      quietZone: PrettyQrQuietZone.modules(quietZoneModules),
      shape: PrettyQrSmoothSymbol(color: color),
    ),
  );
}

String interpolateImageFrameTemplate(
  String template,
  Map<String, String> variables,
) {
  return template.replaceAllMapped(
    RegExp(r'\{(\w+)\}'),
    (match) => variables[match.group(1)] ?? '?',
  );
}

String? _stringValue(img.IfdValue? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

String _trimDecimal(double value, [int precision = 2]) {
  final fixed = value.toStringAsFixed(precision);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

String? _decimalValue(img.IfdValue? value, [int precision = 2]) {
  if (value == null) return null;
  return _trimDecimal(value.toDouble(), precision);
}

String? _exposureValue(img.IfdValue? value) {
  if (value == null) return null;
  final rational = value.toRational();
  if (rational.denominator != 0 && rational.numerator == 1) {
    return '1/${rational.denominator}';
  }
  return _decimalValue(value, 3);
}

String? _gpsValue(img.IfdDirectory gpsIfd, String valueTag, String refTag) {
  final value = gpsIfd[valueTag];
  if (value == null || value.length < 3) return null;
  final degrees = value.toDouble();
  final minutes = value.toDouble(1);
  final seconds = value.toDouble(2);
  var decimal = degrees + minutes / 60.0 + seconds / 3600.0;
  final ref = gpsIfd[refTag]?.toString().trim().toUpperCase();
  if (ref == 'S' || ref == 'W') decimal = -decimal;
  return decimal.toStringAsFixed(6);
}

Map<String, String> imageFrameTemplateVariables({
  required Uint8List imageData,
  String? caption,
  String? filename,
}) {
  final decoded = img.decodeImage(imageData);
  final exif = decoded?.exif;
  final exifIfd = exif?.exifIfd;
  final imageIfd = exif?.imageIfd;
  final gpsIfd = exif?.gpsIfd;

  final hasExif = exif != null && !exif.isEmpty;
  final dateTimeOriginal = hasExif
      ? (_stringValue(exifIfd?['DateTimeOriginal']) ?? '????:??:?? ??:??:??')
      : '2012:03:04 5:06:07';
  final normalizedDateTime =
      dateTimeOriginal.contains('T') || dateTimeOriginal.contains('Z')
      ? _normalizeIsoDateTime(dateTimeOriginal)
      : dateTimeOriginal;
  final parts = normalizedDateTime.split(' ');
  final dateParts = (parts.isNotEmpty ? parts.first : '????:??:??')
      .replaceAll(':', '/')
      .split('/');
  final timeParts = (parts.length > 1 ? parts[1] : '??:??:??').split(':');

  String datePart(int index) =>
      dateParts.length > index ? dateParts[index] : '????';
  String timePart(int index) =>
      timeParts.length > index ? timeParts[index] : '??';
  String stripLeadingZero(String value) =>
      value.startsWith('0') && value.length > 1 ? value.substring(1) : value;

  final filenameWithoutExtension = filename?.replaceFirst(
    RegExp(r'\.[^/.]+$'),
    '',
  );
  const missing = '?';

  return {
    'caption': caption ?? '?',
    'filename': filename ?? '?',
    'filename_without_ext': filenameWithoutExtension ?? '?',
    'year': datePart(0),
    'month': stripLeadingZero(datePart(1)),
    'day': stripLeadingZero(datePart(2)),
    'hour': stripLeadingZero(timePart(0)),
    'minute': stripLeadingZero(timePart(1)),
    'second': stripLeadingZero(timePart(2)),
    '0month': datePart(1),
    '0day': datePart(2),
    '0hour': timePart(0),
    '0minute': timePart(1),
    '0second': timePart(2),
    'camera_model': hasExif
        ? (_stringValue(imageIfd?['Model']) ?? missing)
        : 'Example camera',
    'camera_lens_model': hasExif
        ? (_stringValue(exifIfd?['LensModel']) ?? missing)
        : 'Example lens 123mm f/1.23',
    'camera_mm': hasExif
        ? (_decimalValue(exifIfd?['FocalLength']) ?? missing)
        : '123',
    'camera_mm_35': hasExif
        ? (_decimalValue(exifIfd?['FocalLengthIn35mmFilm'], 0) ?? missing)
        : '123',
    'camera_f': hasExif
        ? (_decimalValue(exifIfd?['FNumber']) ?? missing)
        : '1.23',
    'camera_s': hasExif
        ? (_exposureValue(exifIfd?['ExposureTime']) ?? missing)
        : '1/234',
    'camera_iso': hasExif
        ? (_stringValue(exifIfd?['ISOSpeed']) ?? missing)
        : '123',
    'gps_lat': hasExif && gpsIfd != null
        ? (_gpsValue(gpsIfd, 'GPSLatitude', 'GPSLatitudeRef') ?? missing)
        : '123.000000',
    'gps_long': hasExif && gpsIfd != null
        ? (_gpsValue(gpsIfd, 'GPSLongitude', 'GPSLongitudeRef') ?? missing)
        : '456.000000',
  };
}

String _normalizeIsoDateTime(String value) {
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return value;
  String two(int value) => value.toString().padLeft(2, '0');
  return '${parsed.year.toString().padLeft(4, '0')}:${two(parsed.month)}:${two(parsed.day)} '
      '${two(parsed.hour)}:${two(parsed.minute)}:${two(parsed.second)}';
}

void paintImageFrame({
  required Canvas canvas,
  required ui.Image image,
  required ImageFrameParams params,
  required Map<String, String> variables,
  ui.Image? qrImage,
}) {
  final layout = imageFrameLayout(
    imageWidth: image.width,
    imageHeight: image.height,
    params: params,
  );
  final outputSize = layout.size;
  final outputRect = Offset.zero & outputSize;
  canvas.save();
  canvas.clipPath(imageFrameSquirclePath(outputRect, params.borderRadius));
  canvas.drawRect(outputRect, Paint()..color = params.backgroundColor);
  final imageRect = Rect.fromLTWH(
    layout.paddingLeft.toDouble(),
    layout.paddingTop.toDouble(),
    layout.imageWidth.toDouble(),
    layout.imageHeight.toDouble(),
  );
  canvas.save();
  canvas.clipPath(imageFrameSquirclePath(imageRect, params.borderRadius));
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    imageRect,
    Paint(),
  );
  canvas.restore();

  if (params.labelTop.enabled && layout.paddingTop > 0) {
    _paintImageFrameLabel(
      canvas: canvas,
      rect: Rect.fromLTWH(
        0,
        0,
        layout.width.toDouble(),
        layout.paddingTop.toDouble(),
      ),
      imageAreaHeight: layout.imageHeight,
      paddingLeft: layout.paddingLeft,
      paddingRight: layout.paddingRight,
      params: params.labelTop,
      foregroundColor: params.foregroundColor,
      font: params.font,
      variables: variables,
      qrImage: qrImage,
    );
  }
  if (params.labelBottom.enabled && layout.paddingBottom > 0) {
    _paintImageFrameLabel(
      canvas: canvas,
      rect: Rect.fromLTWH(
        0,
        (layout.height - layout.paddingBottom).toDouble(),
        layout.width.toDouble(),
        layout.paddingBottom.toDouble(),
      ),
      imageAreaHeight: layout.imageHeight,
      paddingLeft: layout.paddingLeft,
      paddingRight: layout.paddingRight,
      params: params.labelBottom,
      foregroundColor: params.foregroundColor,
      font: params.font,
      variables: variables,
      qrImage: qrImage,
    );
  }
  canvas.restore();
}

void _paintImageFrameLabel({
  required Canvas canvas,
  required Rect rect,
  required int imageAreaHeight,
  required int paddingLeft,
  required int paddingRight,
  required ImageFrameLabelParams params,
  required Color foregroundColor,
  required ImageFrameFont font,
  required Map<String, String> variables,
  ui.Image? qrImage,
}) {
  final scaleBase = imageAreaHeight * params.scale;
  final fontSize = scaleBase / 30.0;
  if (fontSize <= 0) return;
  final textsMarginLeft = max(fontSize * 2.0, paddingLeft.toDouble());
  final textsMarginRight = textsMarginLeft;
  final qrSize = scaleBase * 0.1;
  final qrMarginRight = max(
    (rect.height - qrSize) / 2.0,
    paddingRight.toDouble(),
  );
  final fontFamily = switch (font) {
    ImageFrameFont.sansSerif => 'sans-serif',
    ImageFrameFont.serif => 'serif',
  };

  final qrAvailable = params.withQrCode && qrImage != null;
  final textLeftWidth =
      rect.width -
      textsMarginLeft -
      (qrAvailable ? qrSize + qrMarginRight + fontSize : textsMarginRight);
  final centeredWidth = rect.width - textsMarginLeft - textsMarginRight;

  void drawText({
    required String text,
    required double centerY,
    required double size,
    required FontWeight weight,
    required Color color,
    required double maxWidth,
  }) {
    if (text.isEmpty || maxWidth <= 0) return;
    final painter = TextPainter(
      text: TextSpan(
        text: interpolateImageFrameTemplate(text, variables),
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: weight,
          fontFamily: fontFamily,
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textAlign: params.centered ? TextAlign.center : TextAlign.left,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    final x = params.centered
        ? rect.center.dx - painter.width / 2.0
        : rect.left + textsMarginLeft;
    painter.paint(canvas, Offset(x, rect.top + centerY - painter.height / 2.0));
    painter.dispose();
  }

  final bigCenterY = params.textSmall.isEmpty
      ? rect.height / 2.0
      : rect.height / 2.0 - fontSize * 0.9;
  drawText(
    text: params.textBig,
    centerY: bigCenterY,
    size: fontSize,
    weight: FontWeight.bold,
    color: foregroundColor,
    maxWidth: params.centered ? centeredWidth : textLeftWidth,
  );

  final smallCenterY = params.textBig.isEmpty
      ? rect.height / 2.0
      : rect.height / 2.0 + fontSize * 0.9;
  drawText(
    text: params.textSmall,
    centerY: smallCenterY,
    size: fontSize * 0.85,
    weight: FontWeight.normal,
    color: foregroundColor.withValues(alpha: 0.5),
    maxWidth: params.centered ? centeredWidth : textLeftWidth,
  );

  final qr = qrImage;
  if (qrAvailable && qr != null && qrSize > 0) {
    final qrRect = Rect.fromLTWH(
      rect.right - qrSize - qrMarginRight,
      rect.top + (rect.height - qrSize) / 2.0,
      qrSize,
      qrSize,
    );
    canvas.drawImageRect(
      qr,
      Rect.fromLTWH(0, 0, qr.width.toDouble(), qr.height.toDouble()),
      qrRect,
      Paint(),
    );
  }
}

class const ImageFramePainter({
  required final ui.Image image,
  required final ImageFrameParams params,
  required final Map<String, String> variables,
  final ui.Image? qrImage,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final layout = imageFrameLayout(
      imageWidth: image.width,
      imageHeight: image.height,
      params: params,
    );
    final scale = min(
      size.width / max(layout.width, 1),
      size.height / max(layout.height, 1),
    );
    canvas
      ..save()
      ..scale(scale);
    paintImageFrame(
      canvas: canvas,
      image: image,
      params: params,
      variables: variables,
      qrImage: qrImage,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ImageFramePainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.params != params ||
        oldDelegate.variables != variables ||
        oldDelegate.qrImage != qrImage;
  }
}

Future<Uint8List?> renderImageFrame({
  required Uint8List imageData,
  required ImageFrameParams params,
  String? caption,
  String? filename,
  ui.Image? qrImage,
}) async {
  final image = await decodeFrameSourceImage(imageData);
  if (image == null) return null;
  final variables = imageFrameTemplateVariables(
    imageData: imageData,
    caption: caption,
    filename: filename,
  );
  final layout = imageFrameLayout(
    imageWidth: image.width,
    imageHeight: image.height,
    params: params,
  );
  if (layout.width <= 0 || layout.height <= 0) return null;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paintImageFrame(
    canvas: canvas,
    image: image,
    params: params,
    variables: variables,
    qrImage: qrImage,
  );
  final picture = recorder.endRecording();
  final rendered = await picture.toImage(layout.width, layout.height);
  final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  rendered.dispose();
  picture.dispose();
  return bytes?.buffer.asUint8List();
}
