import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/image_effect.dart';
import '../../util/future_with_dialog.dart';
import '../../util/image_effect.dart';
import '../dialog/color_picker_dialog.dart';
import '../dialog/confirmation_dialog.dart';

class const ImageEffectPageArgs({required final Uint8List image});

class const _PenDrag({
  required final ImageEffectType type,
  required final String layerId,
  required final Offset start,
});

class const ImageEffectPage({
  super.key,
  required final Account account,
  required final ImageEffectPageArgs args,
}) extends HookConsumerWidget {
  String _effectLabel(ImageEffectType type) {
    final fxs = t.misskey.imageEffector_.fxs_;
    return switch (type) {
      .checker => fxs.checker,
      .chromaticAberration => fxs.chromaticAberration,
      .colorAdjust => fxs.colorAdjust,
      .colorClamp => fxs.colorClamp,
      .colorClampAdvanced => fxs.colorClampAdvanced,
      .distort => fxs.distort,
      .polkadot => fxs.polkadot,
      .tearing => '${fxs.glitch}: ${fxs.tearing}',
      .grayscale => fxs.grayscale,
      .invert => fxs.invert,
      .mirror => fxs.mirror,
      .stripe => fxs.stripe,
      .threshold => fxs.threshold,
      .zoomLines => fxs.zoomLines,
      .blockNoise => '${fxs.glitch}: ${fxs.blockNoise}',
      .fill => fxs.fill,
      .blur => fxs.blur,
      .pixelate => fxs.pixelate,
      .vignette => fxs.vignette,
      .bloom => fxs.bloom,
    };
  }

  String _paramLabel(String key, ImageEffectType type) {
    final props = t.misskey.imageEffector_.fxProps_;
    return switch (key) {
      'angle' => props.angle,
      'scale' => props.scale,
      'size' => props.size,
      'offsetX' => '${props.offset} X',
      'offsetY' => '${props.offset} Y',
      'scaleX' => '${props.scale} W',
      'scaleY' => '${props.scale} H',
      'ellipse' => props.circle,
      'color' => props.color,
      'opacity' => props.opacity,
      'normalize' => props.normalize,
      'amount' => props.amount,
      'lightness' => props.lightness,
      'contrast' => props.contrast,
      'hue' => props.hue,
      'brightness' => props.brightness,
      'saturation' => props.saturation,
      'max' => props.max,
      'min' => props.min,
      'direction' => props.direction,
      'phase' => props.phase,
      'frequency' =>
        type == .stripe
            ? t.misskey.watermarkEditor_.stripeFrequency
            : props.frequency,
      'strength' => props.strength,
      'radius' => props.radius,
      'additiveBlend' => props.additiveBlend,
      'channelShift' => props.glitchChannelShift,
      'seed' => props.seed,
      'r' || 'rMax' || 'rMin' =>
        key == 'r'
            ? props.redComponent
            : '${key.endsWith('Max') ? props.max : props.min} (${props.redComponent})',
      'g' || 'gMax' || 'gMin' =>
        key == 'g'
            ? props.greenComponent
            : '${key.endsWith('Max') ? props.max : props.min} (${props.greenComponent})',
      'b' || 'bMax' || 'bMin' =>
        key == 'b'
            ? props.blueComponent
            : '${key.endsWith('Max') ? props.max : props.min} (${props.blueComponent})',
      'threshold' =>
        type == .stripe
            ? t.misskey.watermarkEditor_.stripeWidth
            : props.threshold,
      'x' => props.centerX,
      'y' => props.centerY,
      'density' => props.density,
      'outlineThickness' => props.zoomLinesOutlineThickness,
      'maskSize' => props.zoomLinesMaskSize,
      'width' => t.misskey.width,
      'height' => t.misskey.height,
      'majorRadius' => t.misskey.watermarkEditor_.polkadotMainDotRadius,
      'majorOpacity' => t.misskey.watermarkEditor_.polkadotMainDotOpacity,
      'minorDivisions' => t.misskey.watermarkEditor_.polkadotSubDotDivisions,
      'minorRadius' => t.misskey.watermarkEditor_.polkadotSubDotRadius,
      'minorOpacity' => t.misskey.watermarkEditor_.polkadotSubDotOpacity,
      'h' => t.misskey.horizontal,
      'v' => t.misskey.vertical,
      _ => key,
    };
  }

  String _formatParamValue(String key, ImageEffectType type, double value) {
    const percentKeys = {
      'opacity',
      'phase',
      'lightness',
      'contrast',
      'brightness',
      'saturation',
      'size',
      'channelShift',
      'width',
      'height',
      'max',
      'min',
      'offsetX',
      'offsetY',
      'scaleX',
      'scaleY',
      'majorOpacity',
      'minorOpacity',
    };
    final isPercent =
        percentKeys.contains(key) ||
        key.endsWith('Max') ||
        key.endsWith('Min') ||
        (key == 'strength' &&
            (type == .distort ||
                type == .tearing ||
                type == .blockNoise ||
                type == .grayscale ||
                type == .vignette ||
                type == .bloom)) ||
        (key == 'threshold' && (type == .stripe || type == .bloom)) ||
        (key == 'radius' && (type == .vignette || type == .bloom));
    if (isPercent) return '${(value * 100).round()}%';
    return switch (key) {
      'angle' => '${(value * 90).round()}°',
      'hue' => '${(value * 180).round()}°',
      'amount' || 'seed' || 'minorDivisions' => value.round().toString(),
      _ => value.toStringAsFixed(value % 1 == 0 ? 0 : 2),
    };
  }

  Color _paramColor(Object? value) {
    if (value is List && value.length >= 3) {
      return Color.fromRGBO(
        ((value[0] as num) * 255).round(),
        ((value[1] as num) * 255).round(),
        ((value[2] as num) * 255).round(),
        1,
      );
    }
    return Colors.white;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layers = useState<List<ImageEffectLayer>>([]);
    final showAfter = useState(true);
    final penMode = useState<ImageEffectType?>(null);
    final penDrag = useState<_PenDrag?>(null);
    final skipPopConfirmation = useState(false);

    final previewImageFuture = useMemoized(() async {
      final decoded = await decodeEffectImage(args.image);
      if (decoded == null) {
        throw StateError(t.misskey.imageEffector_.failedToLoadImage);
      }
      final maxDimension = math.max(decoded.width, decoded.height);
      if (maxDimension <= 1000) {
        return decoded;
      }
      final scale = 1000 / maxDimension;
      final width = math.max((decoded.width * scale).floor(), 1);
      final height = math.max((decoded.height * scale).floor(), 1);
      final resized = await resizeEffectImage(decoded, width, height);
      decoded.dispose();
      return resized;
    }, []);
    final previewSnapshot = useFuture(previewImageFuture);
    final baseImage = previewSnapshot.data;

    final renderedFuture = useMemoized(() {
      final image = baseImage;
      if (image == null) return Future<ui.Image?>.value();
      return renderImageEffectLayers(image, layers.value);
    }, [baseImage, layers.value]);
    final renderedSnapshot = useFuture(renderedFuture);
    final renderedImage = renderedSnapshot.data;
    useEffect(() {
      return () {
        if (renderedImage != null && !identical(renderedImage, baseImage)) {
          renderedImage.dispose();
        }
      };
    }, [renderedImage, baseImage]);
    useEffect(() {
      return () {
        baseImage?.dispose();
      };
    }, [baseImage]);

    void updateLayer(int index, ImageEffectLayer layer) {
      final updated = List<ImageEffectLayer>.of(layers.value);
      updated[index] = layer;
      layers.value = updated;
    }

    void updateParam(
      ImageEffectLayer layer,
      int index,
      String key,
      Object? value,
    ) {
      final params = Map<String, Object?>.of(layer.params);
      params[key] = value;
      updateLayer(index, copyImageEffectLayer(layer, params: params));
    }

    void removeLayer(int index) {
      final updated = List<ImageEffectLayer>.of(layers.value)..removeAt(index);
      layers.value = updated;
    }

    void moveLayer(int index, int delta) {
      final target = index + delta;
      if (target < 0 || target >= layers.value.length) return;
      final updated = List<ImageEffectLayer>.of(layers.value);
      final layer = updated.removeAt(index);
      updated.insert(target, layer);
      layers.value = updated;
    }

    Widget numberEditor(
      ImageEffectLayer layer,
      int index,
      ImageEffectParamDef param,
    ) {
      final value =
          (layer.params[param.key] as num? ?? param.defaultValue as num? ?? 0)
              .toDouble();
      final effectiveValue = value.clamp(param.min, param.max);
      final divisions = param.step > 0
          ? ((param.max - param.min) / param.step).round()
          : null;
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(_paramLabel(param.key, layer.type))),
              Text(_formatParamValue(param.key, layer.type, effectiveValue)),
            ],
          ),
          Slider(
            value: effectiveValue,
            min: param.min,
            max: param.max,
            divisions: divisions,
            onChanged: (value) => updateParam(layer, index, param.key, value),
          ),
        ],
      );
    }

    Widget paramEditor(
      ImageEffectLayer layer,
      int index,
      ImageEffectParamDef param,
    ) {
      final value = layer.params[param.key];
      switch (param.type) {
        case .number:
        case .seed:
          return numberEditor(layer, index, param);
        case .boolean:
          return SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_paramLabel(param.key, layer.type)),
            value: value as bool? ?? false,
            onChanged: (checked) =>
                updateParam(layer, index, param.key, checked),
          );
        case .numberEnum:
          return DropdownButtonFormField<int>(
            initialValue: (value as num?)?.toInt(),
            decoration: InputDecoration(
              labelText: _paramLabel(param.key, layer.type),
            ),
            items: [
              for (final enumValue in param.enumValues)
                DropdownMenuItem(
                  value: enumValue,
                  child: param.key == 'direction'
                      ? Text(
                          enumValue == 0
                              ? t.misskey.horizontal
                              : t.misskey.vertical,
                        )
                      : param.key == 'h' || param.key == 'v'
                      ? switch ((param.key, enumValue)) {
                          ('h', -1) => const Icon(Icons.arrow_forward),
                          ('h', 1) => const Icon(Icons.arrow_back),
                          ('v', -1) => const Icon(Icons.arrow_downward),
                          ('v', 1) => const Icon(Icons.arrow_upward),
                          ('h', _) => const RotatedBox(
                            quarterTurns: 1,
                            child: Icon(Icons.horizontal_rule),
                          ),
                          (_, _) => const Icon(Icons.horizontal_rule),
                        }
                      : Text(enumValue.toString()),
                ),
            ],
            onChanged: (selected) {
              if (selected != null) {
                updateParam(layer, index, param.key, selected);
              }
            },
          );
        case .color:
          final color = _paramColor(value);
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_paramLabel(param.key, layer.type)),
            trailing: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              child: const SizedBox(width: 28, height: 28),
            ),
            onTap: () async {
              final result = await showColorPickerDialog(
                context,
                initialColor: color,
              );
              if (result == null) return;
              updateParam(layer, index, param.key, [
                result.r,
                result.g,
                result.b,
              ]);
            },
          );
      }
    }

    Widget layerEditor(ImageEffectLayer layer, int index) {
      final spec = imageEffectSpecs[layer.type]!;
      if (spec.params.isEmpty) {
        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(t.misskey.nothingToConfigure),
        );
      }
      return Column(
        children: [
          for (final param in spec.params) paramEditor(layer, index, param),
        ],
      );
    }

    Offset? uvForPosition(Size size, Offset position) {
      final image = baseImage;
      if (image == null) return null;
      final fitted = applyBoxFit(
        BoxFit.contain,
        Size(image.width.toDouble(), image.height.toDouble()),
        size,
      );
      final left = (size.width - fitted.destination.width) / 2;
      final top = (size.height - fitted.destination.height) / 2;
      final x = (position.dx - left) / fitted.destination.width;
      final y = (position.dy - top) / fitted.destination.height;
      if (!x.isFinite || !y.isFinite) return null;
      return Offset(x, y);
    }

    void updatePenRect(Offset start, Offset current, String layerId) {
      final index = layers.value.indexWhere((layer) => layer.id == layerId);
      if (index < 0) return;
      final layer = layers.value[index];
      final params = Map<String, Object?>.of(layer.params);
      params['offsetX'] = start.dx + current.dx - 1;
      params['offsetY'] = start.dy + current.dy - 1;
      params['scaleX'] = (current.dx - start.dx).abs();
      params['scaleY'] = (current.dy - start.dy).abs();
      updateLayer(index, copyImageEffectLayer(layer, params: params));
    }

    void startPenDrag(ImageEffectType type, Offset uv) {
      final layerId = const Uuid().v4();
      final params = defaultImageEffectParams(type);
      params['scaleX'] = 0.1;
      params['scaleY'] = 0.1;
      if (type == .blur) {
        params['radius'] = 10.0;
      }
      params['offsetX'] = uv.dx * 2 - 1;
      params['offsetY'] = uv.dy * 2 - 1;
      final layer = ImageEffectLayer(id: layerId, type: type, params: params);
      layers.value = [...layers.value, layer];
      penDrag.value = _PenDrag(type: type, layerId: layerId, start: uv);
    }

    final controls = ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (var index = 0; index < layers.value.length; index++)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: ExpansionTile(
              title: Text(_effectLabel(layers.value[index].type)),
              childrenPadding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: index == 0 ? null : () => moveLayer(index, -1),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      onPressed: index == layers.value.length - 1
                          ? null
                          : () => moveLayer(index, 1),
                      icon: const Icon(Icons.arrow_downward),
                    ),
                    IconButton(
                      tooltip: t.misskey.delete,
                      onPressed: () => removeLayer(index),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
                layerEditor(layers.value[index], index),
                const SizedBox(height: 16),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: PopupMenuButton<ImageEffectType>(
              tooltip: t.misskey.imageEffector_.addEffect,
              icon: const Icon(Icons.add_circle_outline),
              onSelected: (type) {
                layers.value = [
                  ...layers.value,
                  createImageEffectLayer(const Uuid().v4(), type),
                ];
              },
              itemBuilder: (context) => [
                for (final type in imageEffectSpecs.keys)
                  PopupMenuItem(value: type, child: Text(_effectLabel(type))),
              ],
            ),
          ),
        ),
      ],
    );

    final preview = LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final image = showAfter.value
            ? renderedSnapshot.data ?? baseImage
            : baseImage;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: penMode.value == null
              ? null
              : (details) {
                  final uv = uvForPosition(size, details.localPosition);
                  if (uv != null) startPenDrag(penMode.value!, uv);
                },
          onPanUpdate: penDrag.value == null
              ? null
              : (details) {
                  final drag = penDrag.value!;
                  final uv = uvForPosition(size, details.localPosition);
                  if (uv != null) {
                    updatePenRect(drag.start, uv, drag.layerId);
                  }
                },
          onPanEnd: penDrag.value == null
              ? null
              : (_) {
                  penDrag.value = null;
                  penMode.value = null;
                },
          onPanCancel: penDrag.value == null
              ? null
              : () {
                  penDrag.value = null;
                  penMode.value = null;
                },
          child: Stack(
            children: [
              Positioned.fill(
                child: image == null
                    ? Center(
                        child:
                            previewSnapshot.hasError ||
                                renderedSnapshot.hasError
                            ? const Icon(Icons.error_outline)
                            : const CircularProgressIndicator(),
                      )
                    : Center(
                        child: AspectRatio(
                          aspectRatio: image.width / image.height,
                          child: RawImage(image: image, fit: BoxFit.contain),
                        ),
                      ),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: PopupMenuButton<ImageEffectType>(
                    tooltip: t.misskey.edit,
                    icon: Icon(
                      Icons.edit,
                      color: penMode.value == null
                          ? null
                          : Theme.of(context).colorScheme.primary,
                    ),
                    onSelected: (type) => penMode.value = type,
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: ImageEffectType.fill,
                        child: Text(_effectLabel(.fill)),
                      ),
                      PopupMenuItem(
                        value: ImageEffectType.blur,
                        child: Text(_effectLabel(.blur)),
                      ),
                      PopupMenuItem(
                        value: ImageEffectType.pixelate,
                        child: Text(_effectLabel(.pixelate)),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => showAfter.value = false,
                        child: Text(
                          'Before',
                          style: TextStyle(
                            color: !showAfter.value
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => showAfter.value = true,
                        child: Text(
                          'After',
                          style: TextStyle(
                            color: showAfter.value
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (layers.value.isEmpty || skipPopConfirmation.value) {
          context.pop(result);
          return;
        }
        final confirmed = await confirm(
          context,
          message: t.misskey.imageEffector_.discardChangesConfirm,
        );
        if (!context.mounted) return;
        if (confirmed) context.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(t.misskey.imageEffector_.title)),
        body: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 840) {
              return Row(
                children: [
                  Expanded(child: preview),
                  SizedBox(width: 420, child: controls),
                ],
              );
            }
            return Column(
              children: [
                Expanded(flex: 4, child: preview),
                Expanded(flex: 5, child: controls),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          tooltip: t.misskey.done,
          onPressed: baseImage == null
              ? null
              : () async {
                  if (layers.value.isEmpty) {
                    skipPopConfirmation.value = true;
                    context.pop();
                    return;
                  }
                  final result = await futureWithDialog(
                    context,
                    renderEffectedImage(
                      imageData: args.image,
                      layers: layers.value,
                    ),
                  );
                  if (!context.mounted) return;
                  if (result != null) {
                    skipPopConfirmation.value = true;
                    context.pop(result);
                  }
                },
          child: const Icon(Icons.check),
        ),
      ),
    );
  }
}
