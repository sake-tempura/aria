import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;

import '../model/watermark.dart';
import 'image_frame.dart';

class const PreparedWatermarkLayer({
  required final WatermarkLayer layer,
  final ui.Image? image,
});

Color watermarkLayerColor(WatermarkLayer layer, [double opacity = 1.0]) {
  int channel(double value) => (value.clamp(0.0, 1.0) * 255).round();
  return Color.fromARGB(
    (opacity.clamp(0.0, 1.0) * 255).round(),
    channel(layer.colorR),
    channel(layer.colorG),
    channel(layer.colorB),
  );
}

Future<ui.Image?> decodeUiImage(Uint8List data) async {
  final decoded = img.decodeImage(data);
  if (decoded == null) return null;
  return await uiImageFromPackageImage(img.bakeOrientation(decoded));
}

Future<ui.Image?> loadNetworkWatermarkImage(String url) async {
  try {
    if (url.startsWith('data:')) {
      final data = UriData.fromUri(Uri.parse(url)).contentAsBytes();
      return await decodeUiImage(data);
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
      return null;
    }
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri);
      final response = await request.close().timeout(
        const Duration(seconds: 15),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      final bytes = await consolidateHttpClientResponseBytes(response);
      return await decodeUiImage(bytes);
    } finally {
      client.close();
    }
  } catch (_) {
    return null;
  }
}

Future<ui.Image?> createWatermarkTextImage(String text) async {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  const fontSize = 64.0;
  const margin = fontSize / 2;
  final painter = TextPainter(
    text: TextSpan(
      text: trimmed,
      style: const TextStyle(
        color: Color(0xffffffff),
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        shadows: [Shadow(blurRadius: fontSize / 4)],
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = max(1, (painter.width + margin * 2).ceil());
  final height = max(1, (painter.height + margin * 2).ceil());
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  painter.paint(canvas, const Offset(margin, margin));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  painter.dispose();
  return image;
}

Future<ui.Image> generateWatermarkQrImage({
  required String data,
  ui.Image? avatarImage,
  int size = 512,
}) async {
  final qrImage = await generateProfileQrImage(
    data: data,
    color: const Color(0xff000000),
    size: size,
    quietZoneModules: 3.0,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final sizeRect = Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble());
  canvas.drawRect(sizeRect, Paint()..color = const Color(0xffffffff));
  canvas.drawImageRect(
    qrImage,
    Rect.fromLTWH(0, 0, qrImage.width.toDouble(), qrImage.height.toDouble()),
    sizeRect,
    Paint(),
  );
  qrImage.dispose();
  if (avatarImage != null) {
    final logoSize = size * 0.25;
    final logoRect = Rect.fromCenter(
      center: sizeRect.center,
      width: logoSize,
      height: logoSize,
    );
    final padding = size * 16 / 512;
    canvas.drawCircle(
      logoRect.center,
      logoSize / 2 + padding,
      Paint()..color = const Color(0xffffffff),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(logoRect));
    canvas.drawImageRect(
      avatarImage,
      Rect.fromLTWH(
        0,
        0,
        avatarImage.width.toDouble(),
        avatarImage.height.toDouble(),
      ),
      logoRect,
      Paint()..filterQuality = FilterQuality.high,
    );
    canvas.restore();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  picture.dispose();
  return image;
}

Future<List<PreparedWatermarkLayer>> prepareWatermarkLayers(
  List<WatermarkLayer> layers, {
  Future<ui.Image?> Function(String url)? imageLoader,
  Future<ui.Image?> Function()? avatarLoader,
  String? qrDataFallback,
}) async {
  final effectiveImageLoader = imageLoader ?? loadNetworkWatermarkImage;
  final prepared = <PreparedWatermarkLayer>[];
  ui.Image? avatarImage;
  var avatarLoaded = false;

  for (final layer in layers) {
    ui.Image? image;
    switch (layer.type) {
      case WatermarkLayerType.text:
        image = await createWatermarkTextImage(layer.text);
      case WatermarkLayerType.image:
        final url = layer.imageUrl;
        if (url != null && url.trim().isNotEmpty) {
          image = await effectiveImageLoader(url);
        }
      case WatermarkLayerType.qr:
        final data = layer.data.trim().isNotEmpty
            ? layer.data.trim()
            : qrDataFallback;
        if (data != null && data.isNotEmpty) {
          if (!avatarLoaded) {
            avatarLoaded = true;
            try {
              avatarImage = await avatarLoader?.call();
            } catch (_) {
              avatarImage = null;
            }
          }
          image = await generateWatermarkQrImage(
            data: data,
            avatarImage: avatarImage,
          );
        }
      case WatermarkLayerType.stripe:
      case WatermarkLayerType.polkadot:
      case WatermarkLayerType.checker:
        break;
    }
    prepared.add(PreparedWatermarkLayer(layer: layer, image: image));
  }
  return prepared;
}

Size _watermarkSize({
  required Size outputSize,
  required Size sourceSize,
  required bool cover,
  required double scale,
}) {
  final wmAspect = sourceSize.width / sourceSize.height;
  final outAspect = outputSize.width / outputSize.height;
  if (cover) {
    if (wmAspect >= outAspect) {
      final height = outputSize.height * scale;
      return Size(height * wmAspect, height);
    }
    final width = outputSize.width * scale;
    return Size(width, width / wmAspect);
  }
  if (wmAspect >= outAspect) {
    final width = outputSize.width * scale;
    return Size(width, width / wmAspect);
  }
  final height = outputSize.height * scale;
  return Size(height * wmAspect, height);
}

Rect _watermarkRect({
  required Size outputSize,
  required Size watermarkSize,
  required WatermarkLayer layer,
  required double theta,
}) {
  final marginX = layer.repeat
      ? watermarkSize.width * layer.margin
      : outputSize.width * layer.margin;
  final marginY = layer.repeat
      ? watermarkSize.height * layer.margin
      : outputSize.height * layer.margin;
  var rotateX = 0.0;
  var rotateY = 0.0;
  if (theta.abs() > 1e-6 && !layer.noBoundingBoxExpansion) {
    rotateX =
        ((watermarkSize.width * cos(theta)).abs() +
                (watermarkSize.height * sin(theta)).abs() -
                watermarkSize.width)
            .abs() *
        0.5;
    rotateY =
        ((watermarkSize.width * sin(theta)).abs() +
                (watermarkSize.height * cos(theta)).abs() -
                watermarkSize.height)
            .abs() *
        0.5;
  }
  final x = switch (layer.alignX) {
    WatermarkAlignX.left => rotateX + marginX,
    WatermarkAlignX.center => (outputSize.width - watermarkSize.width) * 0.5,
    WatermarkAlignX.right =>
      outputSize.width - watermarkSize.width - marginX - rotateX,
  };
  final y = switch (layer.alignY) {
    WatermarkAlignY.top => rotateY + marginY,
    WatermarkAlignY.center => (outputSize.height - watermarkSize.height) * 0.5,
    WatermarkAlignY.bottom =>
      outputSize.height - watermarkSize.height - marginY - rotateY,
  };
  return Rect.fromLTWH(x, y, watermarkSize.width, watermarkSize.height);
}

void _paintWatermarkImageLayer({
  required Canvas canvas,
  required Size outputSize,
  required WatermarkLayer layer,
  required ui.Image image,
}) {
  final sourceRect = Rect.fromLTWH(
    0,
    0,
    image.width.toDouble(),
    image.height.toDouble(),
  );
  final wmSize = _watermarkSize(
    outputSize: outputSize,
    sourceSize: Size(image.width.toDouble(), image.height.toDouble()),
    cover: layer.cover,
    scale: layer.scale.clamp(0.0, 1.0),
  );
  if (wmSize.width <= 0 || wmSize.height <= 0) return;
  final theta = layer.angle * pi;
  final rect = _watermarkRect(
    outputSize: outputSize,
    watermarkSize: wmSize,
    layer: layer,
    theta: theta,
  );
  final center = rect.center;
  final paint = Paint()
    ..filterQuality = FilterQuality.high
    ..color = Color.fromRGBO(255, 255, 255, layer.opacity.clamp(0.0, 1.0));

  canvas.save();
  canvas.clipRect(Offset.zero & outputSize);
  canvas.translate(center.dx, center.dy);
  canvas.rotate(theta);
  canvas.translate(-center.dx, -center.dy);
  if (layer.repeat) {
    final marginX = wmSize.width * layer.margin;
    final marginY = wmSize.height * layer.margin;
    final tileWidth = wmSize.width + marginX * 2;
    final tileHeight = wmSize.height + marginY * 2;
    if (tileWidth <= 0 || tileHeight <= 0) {
      canvas.restore();
      return;
    }
    final gridOrigin = rect.topLeft - Offset(marginX, marginY);
    final diagonal = sqrt(
      outputSize.width * outputSize.width +
          outputSize.height * outputSize.height,
    );
    final minX = -diagonal;
    final maxX = outputSize.width + diagonal;
    final minY = -diagonal;
    final maxY = outputSize.height + diagonal;
    final startX =
        gridOrigin.dx +
        ((minX - gridOrigin.dx) / tileWidth).floor() * tileWidth;
    final startY =
        gridOrigin.dy +
        ((minY - gridOrigin.dy) / tileHeight).floor() * tileHeight;
    for (var y = startY; y < maxY; y += tileHeight) {
      for (var x = startX; x < maxX; x += tileWidth) {
        canvas.drawImageRect(
          image,
          sourceRect,
          Rect.fromLTWH(x + marginX, y + marginY, wmSize.width, wmSize.height),
          paint,
        );
      }
    }
  } else {
    canvas.drawImageRect(image, sourceRect, rect, paint);
  }
  canvas.restore();
}

void _paintRotatedPattern({
  required Canvas canvas,
  required Size outputSize,
  required double angle,
  required void Function(Canvas canvas, double extent) paint,
}) {
  final center = outputSize.center(Offset.zero);
  final extent =
      sqrt(
        outputSize.width * outputSize.width +
            outputSize.height * outputSize.height,
      ) +
      max(outputSize.width, outputSize.height);
  canvas.save();
  canvas.clipRect(Offset.zero & outputSize);
  canvas.translate(center.dx, center.dy);
  canvas.rotate(angle);
  paint(canvas, extent);
  canvas.restore();
}

void _paintStripeLayer({
  required Canvas canvas,
  required Size outputSize,
  required WatermarkLayer layer,
}) {
  final frequency = max(1.0, layer.frequency);
  final cycles = frequency * frequency / (2 * pi);
  final base = min(outputSize.width, outputSize.height);
  final period = max(1.0, base / max(1.0, cycles));
  final threshold = layer.threshold.clamp(0.0, 1.0);
  final fraction = acos((1 - 2 * threshold).clamp(-1.0, 1.0)) / pi;
  final stripeWidth = period * fraction;
  final paint = Paint()..color = watermarkLayerColor(layer, layer.opacity);
  _paintRotatedPattern(
    canvas: canvas,
    outputSize: outputSize,
    angle: -layer.angle * pi / 2,
    paint: (canvas, extent) {
      final start = (-extent / period).floor();
      final end = (extent / period).ceil();
      for (var index = start; index <= end; index++) {
        canvas.drawRect(
          Rect.fromLTWH(
            index * period - stripeWidth / 2,
            -extent,
            stripeWidth,
            extent * 2,
          ),
          paint,
        );
      }
    },
  );
}

void _paintCheckerLayer({
  required Canvas canvas,
  required Size outputSize,
  required WatermarkLayer layer,
}) {
  final unit = max(
    1.0,
    min(outputSize.width, outputSize.height) / max(0.1, layer.scale),
  );
  final paint = Paint()..color = watermarkLayerColor(layer, layer.opacity);
  _paintRotatedPattern(
    canvas: canvas,
    outputSize: outputSize,
    angle: -layer.angle * pi,
    paint: (canvas, extent) {
      final start = (-extent / unit).floor();
      final end = (extent / unit).ceil();
      for (var y = start; y <= end; y++) {
        for (var x = start; x <= end; x++) {
          if ((x + y).isEven) continue;
          canvas.drawRect(Rect.fromLTWH(x * unit, y * unit, unit, unit), paint);
        }
      }
    },
  );
}

void _paintPolkadotLayer({
  required Canvas canvas,
  required Size outputSize,
  required WatermarkLayer layer,
}) {
  final majorPeriod = max(
    2.0,
    min(outputSize.width, outputSize.height) / max(0.1, layer.scale),
  );
  final divisions = max(1.0, layer.minorDivisions);
  final minorPeriod = majorPeriod / divisions;
  final majorRadius = majorPeriod * layer.majorRadius / 2;
  final minorRadius = minorPeriod * layer.minorRadius / 2;
  final majorPaint = Paint()
    ..color = watermarkLayerColor(layer, layer.majorOpacity);
  final minorPaint = Paint()
    ..color = watermarkLayerColor(layer, layer.minorOpacity);
  _paintRotatedPattern(
    canvas: canvas,
    outputSize: outputSize,
    angle: -layer.angle * pi,
    paint: (canvas, extent) {
      if (minorRadius > 0 && layer.minorOpacity > 0) {
        final startX = (-extent / minorPeriod).floor();
        final endX = (extent / minorPeriod).ceil();
        final startY = (-extent / minorPeriod).floor();
        final endY = (extent / minorPeriod).ceil();
        for (var y = startY; y <= endY; y++) {
          for (var x = startX; x <= endX; x++) {
            canvas.drawCircle(
              Offset(x * minorPeriod, y * minorPeriod),
              minorRadius,
              minorPaint,
            );
          }
        }
      }
      if (majorRadius > 0 && layer.majorOpacity > 0) {
        final startX = (-extent / majorPeriod).floor();
        final endX = (extent / majorPeriod).ceil();
        final startY = (-extent / majorPeriod).floor();
        final endY = (extent / majorPeriod).ceil();
        for (var y = startY; y <= endY; y++) {
          for (var x = startX; x <= endX; x++) {
            canvas.drawCircle(
              Offset(x * majorPeriod, y * majorPeriod),
              majorRadius,
              majorPaint,
            );
          }
        }
      }
    },
  );
}

void paintWatermarkLayers({
  required Canvas canvas,
  required Size outputSize,
  required List<PreparedWatermarkLayer> layers,
}) {
  for (final prepared in layers) {
    final layer = prepared.layer;
    switch (layer.type) {
      case WatermarkLayerType.text:
      case WatermarkLayerType.image:
      case WatermarkLayerType.qr:
        final image = prepared.image;
        if (image != null) {
          _paintWatermarkImageLayer(
            canvas: canvas,
            outputSize: outputSize,
            layer: layer,
            image: image,
          );
        }
      case WatermarkLayerType.stripe:
        _paintStripeLayer(canvas: canvas, outputSize: outputSize, layer: layer);
      case WatermarkLayerType.polkadot:
        _paintPolkadotLayer(
          canvas: canvas,
          outputSize: outputSize,
          layer: layer,
        );
      case WatermarkLayerType.checker:
        _paintCheckerLayer(
          canvas: canvas,
          outputSize: outputSize,
          layer: layer,
        );
    }
  }
}

class WatermarkPainter({
  required final ui.Image image,
  required final List<PreparedWatermarkLayer> layers,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outputSize = Size(image.width.toDouble(), image.height.toDouble());
    canvas.save();
    canvas.scale(
      size.width / outputSize.width,
      size.height / outputSize.height,
    );
    canvas.drawImage(image, Offset.zero, Paint());
    paintWatermarkLayers(
      canvas: canvas,
      outputSize: outputSize,
      layers: layers,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(WatermarkPainter oldDelegate) {
    return oldDelegate.image != image || oldDelegate.layers != layers;
  }
}

Future<Uint8List?> renderWatermarkImage({
  required Uint8List imageData,
  required List<WatermarkLayer> layers,
  Future<ui.Image?> Function(String url)? imageLoader,
  Future<ui.Image?> Function()? avatarLoader,
  String? qrDataFallback,
}) async {
  if (layers.isEmpty) return null;
  final baseImage = await decodeFrameSourceImage(imageData);
  if (baseImage == null) return null;
  final prepared = await prepareWatermarkLayers(
    layers,
    imageLoader: imageLoader,
    avatarLoader: avatarLoader,
    qrDataFallback: qrDataFallback,
  );
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final outputSize = Size(
    baseImage.width.toDouble(),
    baseImage.height.toDouble(),
  );
  canvas.drawImage(baseImage, Offset.zero, Paint());
  paintWatermarkLayers(
    canvas: canvas,
    outputSize: outputSize,
    layers: prepared,
  );
  final picture = recorder.endRecording();
  final rendered = await picture.toImage(baseImage.width, baseImage.height);
  picture.dispose();
  baseImage.dispose();
  final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
  rendered.dispose();
  return bytes?.buffer.asUint8List();
}
