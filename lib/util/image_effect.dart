// ignore_for_file: unnecessary_type_name_in_constructor

import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import '../model/image_effect.dart';

double _num(Map<String, Object?> params, String key) {
  return (params[key] as num? ?? 0).toDouble();
}

bool _bool(Map<String, Object?> params, String key) {
  return params[key] as bool? ?? false;
}

List<double> _color(Map<String, Object?> params, String key) {
  final color = params[key];
  if (color is List && color.length >= 3) {
    return [
      (color[0] as num).toDouble(),
      (color[1] as num).toDouble(),
      (color[2] as num).toDouble(),
    ];
  }
  return const [1, 1, 1];
}

class _UniformWriter {
  _UniformWriter(this.shader);

  final ui.FragmentShader shader;
  int index = 0;

  void float(num value) {
    shader.setFloat(index++, value.toDouble());
  }

  void boolean(bool value) {
    float(value ? 1 : 0);
  }

  void vec2(num x, num y) {
    float(x);
    float(y);
  }

  void color(List<double> value) {
    float(value[0]);
    float(value[1]);
    float(value[2]);
  }
}

class ImageEffectRandom {
  ImageEffectRandom(String seed) {
    final key = List<int>.filled(256, 0);
    var smear = 0;
    var keyIndex = 0;
    while (keyIndex < seed.length) {
      final index = 255 & keyIndex;
      key[index] =
          255 & ((smear ^= key[index] * 19) + seed.codeUnitAt(keyIndex++));
    }
    var keyLength = seed.length;
    if (keyLength == 0) keyLength = 1;
    for (var i = 0; i < 256; i++) {
      s[i] = i;
    }
    var j = 0;
    for (var i = 0; i < 256; i++) {
      final t = s[i];
      j = 255 & (j + key[i % keyLength] + t);
      s[i] = s[j];
      s[j] = t;
    }
    _g(256);
  }

  final List<int> s = List<int>.filled(256, 0);
  int i = 0;
  int j = 0;

  int _g(int count) {
    var r = 0;
    var remaining = count;
    while (remaining-- > 0) {
      i = 255 & (i + 1);
      final t = s[i];
      j = 255 & (j + t);
      final sj = s[j];
      s[i] = sj;
      s[j] = t;
      r = r * 256 + s[255 & (sj + t)];
    }
    return r;
  }

  double next() {
    var n = _g(6);
    var d = 281474976710656.0;
    var x = 0;
    while (n < 4503599627370496) {
      n = (n + x) * 256;
      d *= 256;
      x = _g(1);
    }
    while (n >= 9007199254740992) {
      n ~/= 2;
      d /= 2;
      x >>= 1;
    }
    return (n + x) / d;
  }
}

final _programCache = <String, Future<ui.FragmentProgram>>{};

Future<ui.FragmentProgram> _programFor(ImageEffectType type) {
  return _programCache.putIfAbsent(
    type.shaderAsset,
    () => ui.FragmentProgram.fromAsset(type.shaderAsset),
  );
}

void _setUniforms(
  ui.FragmentShader shader,
  ImageEffectLayer layer,
  int width,
  int height,
) {
  final params = layer.params;
  final writer = _UniformWriter(shader)..vec2(width, height);

  switch (layer.type) {
    case .grayscale:
      writer.float((params['strength'] as num? ?? 1).toDouble());
    case .invert:
      writer
        ..boolean(_bool(params, 'r'))
        ..boolean(_bool(params, 'g'))
        ..boolean(_bool(params, 'b'));
    case .threshold:
      writer
        ..float(_num(params, 'r'))
        ..float(_num(params, 'g'))
        ..float(_num(params, 'b'));
    case .colorClamp:
      final maxValue = _num(params, 'max');
      final minValue = 1 + _num(params, 'min');
      for (var i = 0; i < 3; i++) {
        writer
          ..float(maxValue)
          ..float(minValue);
      }
    case .colorClampAdvanced:
      writer
        ..float(_num(params, 'rMax'))
        ..float(1 + _num(params, 'rMin'))
        ..float(_num(params, 'gMax'))
        ..float(1 + _num(params, 'gMin'))
        ..float(_num(params, 'bMax'))
        ..float(1 + _num(params, 'bMin'));
    case .mirror:
      writer
        ..float(_num(params, 'h'))
        ..float(_num(params, 'v'));
    case .distort:
      writer
        ..float(_num(params, 'phase'))
        ..float(_num(params, 'frequency'))
        ..float(_num(params, 'strength'))
        ..float(_num(params, 'direction'));
    case .stripe:
      writer
        ..float(_num(params, 'angle') / 2)
        ..float(pow(_num(params, 'frequency'), 2))
        ..float(0)
        ..float(_num(params, 'threshold'))
        ..color(_color(params, 'color'))
        ..float(_num(params, 'opacity'));
    case .checker:
      writer
        ..float(_num(params, 'angle') / 2)
        ..float(pow(_num(params, 'scale'), 2))
        ..color(_color(params, 'color'))
        ..float(_num(params, 'opacity'));
    case .polkadot:
      writer
        ..float(_num(params, 'angle') / 2)
        ..float(pow(_num(params, 'scale'), 2))
        ..float(_num(params, 'majorRadius'))
        ..float(_num(params, 'majorOpacity'))
        ..float(_num(params, 'minorDivisions'))
        ..float(_num(params, 'minorRadius'))
        ..float(_num(params, 'minorOpacity'))
        ..color(_color(params, 'color'));
    case .fill:
      writer
        ..vec2(_num(params, 'offsetX') / 2, _num(params, 'offsetY') / 2)
        ..vec2(_num(params, 'scaleX') / 2, _num(params, 'scaleY') / 2)
        ..boolean(_bool(params, 'ellipse'))
        ..float(_num(params, 'angle') / 2)
        ..color(_color(params, 'color'))
        ..float(_num(params, 'opacity'));
    case .blur:
      writer
        ..vec2(_num(params, 'offsetX') / 2, _num(params, 'offsetY') / 2)
        ..vec2(_num(params, 'scaleX') / 2, _num(params, 'scaleY') / 2)
        ..boolean(_bool(params, 'ellipse'))
        ..float(_num(params, 'angle') / 2)
        ..float(_num(params, 'radius'));
    case .pixelate:
      writer
        ..vec2(_num(params, 'offsetX') / 2, _num(params, 'offsetY') / 2)
        ..vec2(_num(params, 'scaleX') / 2, _num(params, 'scaleY') / 2)
        ..boolean(_bool(params, 'ellipse'))
        ..float(_num(params, 'angle') / 2)
        ..float(pow(_num(params, 'strength'), 2));
    case .chromaticAberration:
      writer
        ..float(_num(params, 'amount'))
        ..float(0)
        ..boolean(_bool(params, 'normalize'));
    case .colorAdjust:
      writer
        ..float(_num(params, 'brightness'))
        ..float(_num(params, 'contrast'))
        ..float(_num(params, 'hue') / 2)
        ..float(_num(params, 'lightness'))
        ..float(_num(params, 'saturation'));
    case .zoomLines:
      writer
        ..vec2(_num(params, 'x') / 2, _num(params, 'y') / 2)
        ..float(pow(_num(params, 'frequency'), 2))
        ..float(1 - _num(params, 'density'))
        ..float(_num(params, 'outlineThickness'))
        ..float(_num(params, 'maskSize'));
    case .tearing:
      final amount = _num(params, 'amount').round().clamp(0, 128);
      final random = ImageEffectRandom(_num(params, 'seed').round().toString());
      final origins = List<double>.filled(128, 0);
      final strengths = List<double>.filled(128, 0);
      final heights = List<double>.filled(128, 0);
      for (var i = 0; i < amount; i++) {
        origins[i] = random.next();
        strengths[i] = (1 - random.next() * 2) * _num(params, 'strength');
        heights[i] = random.next() * _num(params, 'size');
      }
      writer.float(amount);
      for (final value in strengths) {
        writer.float(value);
      }
      for (final value in origins) {
        writer.float(value);
      }
      for (final value in heights) {
        writer.float(value);
      }
      writer.float(_num(params, 'channelShift'));
    case .blockNoise:
      final amount = _num(params, 'amount').round().clamp(0, 128);
      final random = ImageEffectRandom(_num(params, 'seed').round().toString());
      final strengths = List<double>.filled(128, 0);
      final origins = List<double>.filled(128 * 2, 0);
      final sizes = List<double>.filled(128 * 2, 0);
      for (var i = 0; i < amount; i++) {
        origins[i * 2] = random.next();
        origins[i * 2 + 1] = random.next();
        strengths[i] = (1 - random.next() * 2) * _num(params, 'strength');
        sizes[i * 2] = _num(params, 'width');
        sizes[i * 2 + 1] = _num(params, 'height');
      }
      writer.float(amount);
      for (final value in strengths) {
        writer.float(value);
      }
      for (final value in origins) {
        writer.float(value);
      }
      for (final value in sizes) {
        writer.float(value);
      }
      writer.float(_num(params, 'channelShift'));
    case .vignette:
      writer
        ..float(_num(params, 'strength'))
        ..float(_num(params, 'radius'));
    case .bloom:
      writer
        ..float(_num(params, 'threshold'))
        ..float(_num(params, 'strength'))
        ..float(_num(params, 'radius'))
        ..boolean(_bool(params, 'additiveBlend'));
  }
}

Future<ui.Image> _renderEffectLayer(
  ui.Image input,
  ImageEffectLayer layer,
) async {
  final program = await _programFor(layer.type);
  final shader = program.fragmentShader();
  _setUniforms(shader, layer, input.width, input.height);
  shader.setImageSampler(0, input);

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final rect = ui.Rect.fromLTWH(
    0,
    0,
    input.width.toDouble(),
    input.height.toDouble(),
  );
  canvas.drawRect(rect, ui.Paint()..shader = shader);
  final picture = recorder.endRecording();
  final output = await picture.toImage(input.width, input.height);
  picture.dispose();
  return output;
}

Future<ui.Image> renderImageEffectLayers(
  ui.Image input,
  List<ImageEffectLayer> layers,
) async {
  var current = input;
  for (final layer in layers) {
    final next = await _renderEffectLayer(current, layer);
    if (!identical(current, input)) {
      current.dispose();
    }
    current = next;
  }
  return current;
}

Future<ui.Image?> decodeEffectImage(Uint8List data) async {
  final decoded = img.decodeImage(data);
  if (decoded == null) return null;
  final oriented = img.bakeOrientation(decoded);
  final png = img.encodePng(oriented);
  final codec = await ui.instantiateImageCodec(png);
  final frame = await codec.getNextFrame();
  return frame.image;
}

Future<ui.Image> resizeEffectImage(
  ui.Image image,
  int width,
  int height,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(
    image,
    ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.none,
  );
  final picture = recorder.endRecording();
  final resized = await picture.toImage(width, height);
  picture.dispose();
  return resized;
}

Future<Uint8List?> renderEffectedImage({
  required Uint8List imageData,
  required List<ImageEffectLayer> layers,
}) async {
  final decoded = await decodeEffectImage(imageData);
  if (decoded == null) return null;
  final rendered = await renderImageEffectLayers(decoded, layers);
  if (!identical(rendered, decoded)) {
    decoded.dispose();
  }
  final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
  rendered.dispose();
  return bytes?.buffer.asUint8List();
}
