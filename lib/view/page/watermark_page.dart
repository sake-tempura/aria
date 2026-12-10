import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:uuid/uuid.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/watermark.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/cache_manager_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/watermark.dart';
import '../dialog/color_picker_dialog.dart';
import '../dialog/confirmation_dialog.dart';
import 'drive_page.dart';

class const WatermarkPageArgs({
  final Uint8List? image,
  final List<WatermarkLayer> layers = const [],
  final bool presetEditMode = false,
  final bool returnLayers = false,
  final String presetName = '',
});

class const WatermarkEditorResult({
  required final List<WatermarkLayer> layers,
  final String presetName = '',
});

Uint8List createWatermarkSampleImageData({
  int width = 1500,
  int height = 1000,
}) {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final fx = x / (image.width - 1);
      final fy = y / (image.height - 1);
      image.setPixelRgb(
        x,
        y,
        (70 + 100 * fx).round(),
        (90 + 80 * fy).round(),
        (150 + 70 * (1 - fx)).round(),
      );
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

class const WatermarkPage({
  super.key,
  required final Account account,
  required final WatermarkPageArgs args,
}) extends HookConsumerWidget {
  String _layerTypeLabel(WatermarkLayerType type) {
    return switch (type) {
      WatermarkLayerType.text => t.misskey.watermarkEditor_.text,
      WatermarkLayerType.image => t.misskey.watermarkEditor_.image,
      WatermarkLayerType.qr => t.misskey.watermarkEditor_.qr,
      WatermarkLayerType.stripe => t.misskey.watermarkEditor_.stripe,
      WatermarkLayerType.polkadot => t.misskey.watermarkEditor_.polkadot,
      WatermarkLayerType.checker => t.misskey.watermarkEditor_.checker,
    };
  }

  String _alignXLabel(WatermarkAlignX align) {
    return switch (align) {
      WatermarkAlignX.left => t.misskey.left,
      WatermarkAlignX.center => t.misskey.center,
      WatermarkAlignX.right => t.misskey.right,
    };
  }

  String _alignYLabel(WatermarkAlignY align) {
    return switch (align) {
      WatermarkAlignY.top => t.misskey.top,
      WatermarkAlignY.center => t.misskey.center,
      WatermarkAlignY.bottom => t.misskey.bottom,
    };
  }

  WatermarkLayer _createLayer(WatermarkLayerType type, String username) {
    final id = const Uuid().v4();
    return switch (type) {
      WatermarkLayerType.text => WatermarkLayer.text(id, username),
      WatermarkLayerType.image => WatermarkLayer.image(id),
      WatermarkLayerType.qr => WatermarkLayer.qr(id),
      WatermarkLayerType.stripe => WatermarkLayer.stripe(id),
      WatermarkLayerType.polkadot => WatermarkLayer.polkadot(id),
      WatermarkLayerType.checker => WatermarkLayer.checker(id),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layers = useState<List<WatermarkLayer>>(List.of(args.layers));
    final presetName = useState(args.presetName);
    final initialImageData = useMemoized(
      () => args.image ?? createWatermarkSampleImageData(),
    );
    final imageData = useState(initialImageData);
    final skipPopConfirmation = useState(false);
    final baseImageFuture = useMemoized(() => decodeUiImage(imageData.value), [
      imageData.value,
    ]);
    final baseImage = useFuture(baseImageFuture).data;
    final i = ref.watch(iNotifierProvider(account)).value;
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));

    Future<ui.Image?> loadImage(String url) async {
      try {
        final file = await ref.read(cacheManagerProvider).getSingleFile(url);
        return await decodeUiImage(await file.readAsBytes());
      } catch (_) {
        return null;
      }
    }

    final qrDataFallback = i == null
        ? null
        : serverUrl.replace(path: 'users/${i.id}').toString();
    final preparedFuture = useMemoized(
      () => prepareWatermarkLayers(
        layers.value,
        imageLoader: loadImage,
        avatarLoader: i?.avatarUrl == null
            ? null
            : () => loadImage(i!.avatarUrl!.toString()),
        qrDataFallback: qrDataFallback,
      ),
      [layers.value, i?.avatarUrl, qrDataFallback],
    );
    final prepared = useFuture(preparedFuture).data;

    void updateLayer(int index, WatermarkLayer layer) {
      final updated = List<WatermarkLayer>.of(layers.value);
      updated[index] = layer;
      layers.value = updated;
    }

    void removeLayer(int index) {
      final updated = List<WatermarkLayer>.of(layers.value)..removeAt(index);
      layers.value = updated;
    }

    void moveLayer(int index, int delta) {
      final target = index + delta;
      if (target < 0 || target >= layers.value.length) return;
      final updated = List<WatermarkLayer>.of(layers.value);
      final layer = updated.removeAt(index);
      updated.insert(target, layer);
      layers.value = updated;
    }

    Widget slider({
      required String label,
      required double value,
      required double min,
      required double max,
      required ValueChanged<double> onChanged,
      int? divisions,
      String Function(double)? format,
    }) {
      final effectiveValue = value.clamp(min, max);
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text(
                format?.call(effectiveValue) ??
                    effectiveValue.toStringAsFixed(2),
              ),
            ],
          ),
          Slider(
            value: effectiveValue,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      );
    }

    Widget percentSlider({
      required String label,
      required double value,
      required double min,
      required double max,
      required ValueChanged<double> onChanged,
    }) {
      return slider(
        label: label,
        value: value,
        min: min,
        max: max,
        divisions: ((max - min) * 100).round(),
        format: (value) => '${(value * 100).toStringAsFixed(1)}%',
        onChanged: onChanged,
      );
    }

    Widget alignEditor(WatermarkLayer layer, int index) {
      return Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<WatermarkAlignX>(
              initialValue: layer.alignX,
              decoration: InputDecoration(
                labelText: '${t.misskey.watermarkEditor_.position} X',
              ),
              items: [
                for (final align in WatermarkAlignX.values)
                  DropdownMenuItem(
                    value: align,
                    child: Text(_alignXLabel(align)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  updateLayer(index, layer.copyWith(alignX: value));
                }
              },
            ),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: DropdownButtonFormField<WatermarkAlignY>(
              initialValue: layer.alignY,
              decoration: InputDecoration(
                labelText: '${t.misskey.watermarkEditor_.position} Y',
              ),
              items: [
                for (final align in WatermarkAlignY.values)
                  DropdownMenuItem(
                    value: align,
                    child: Text(_alignYLabel(align)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  updateLayer(index, layer.copyWith(alignY: value));
                }
              },
            ),
          ),
        ],
      );
    }

    Widget colorEditor(WatermarkLayer layer, int index) {
      final color = watermarkLayerColor(layer);
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t.misskey.color),
        trailing: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: const SizedBox(width: 28, height: 28),
        ),
        onTap: () async {
          final result = await showColorPickerDialog(
            context,
            initialColor: color,
            showAlpha: false,
          );
          if (result == null) return;
          updateLayer(
            index,
            layer.copyWith(
              colorR: result.r,
              colorG: result.g,
              colorB: result.b,
            ),
          );
        },
      );
    }

    Widget commonImageLayerEditor(WatermarkLayer layer, int index) {
      return Column(
        children: [
          alignEditor(layer, index),
          percentSlider(
            label: t.misskey.watermarkEditor_.margin,
            value: layer.margin,
            min: 0,
            max: 0.25,
            onChanged: (value) =>
                updateLayer(index, layer.copyWith(margin: value)),
          ),
          percentSlider(
            label: t.misskey.watermarkEditor_.scale,
            value: layer.scale,
            min: 0,
            max: 1,
            onChanged: (value) =>
                updateLayer(index, layer.copyWith(scale: value)),
          ),
          if (layer.type != WatermarkLayerType.qr)
            slider(
              label: t.misskey.watermarkEditor_.angle,
              value: layer.angle,
              min: -1,
              max: 1,
              divisions: 200,
              onChanged: (value) =>
                  updateLayer(index, layer.copyWith(angle: value)),
            ),
          percentSlider(
            label: t.misskey.watermarkEditor_.opacity,
            value: layer.opacity,
            min: 0,
            max: 1,
            onChanged: (value) =>
                updateLayer(index, layer.copyWith(opacity: value)),
          ),
        ],
      );
    }

    Widget layerEditor(WatermarkLayer layer, int index) {
      switch (layer.type) {
        case WatermarkLayerType.text:
          return Column(
            children: [
              TextFormField(
                key: ValueKey('text-${layer.id}'),
                initialValue: layer.text,
                decoration: InputDecoration(
                  labelText: t.misskey.watermarkEditor_.text,
                ),
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(text: value)),
              ),
              commonImageLayerEditor(layer, index),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.misskey.watermarkEditor_.repeat),
                value: layer.repeat,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(repeat: value)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.misskey.watermarkEditor_.preserveBoundingRect),
                value: !layer.noBoundingBoxExpansion,
                onChanged: (value) => updateLayer(
                  index,
                  layer.copyWith(noBoundingBoxExpansion: !value),
                ),
              ),
            ],
          );
        case WatermarkLayerType.image:
          return Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.image),
                title: Text(
                  layer.imageUrl == null
                      ? t.misskey.selectFile
                      : (layer.imageUrl!.split('/').last.isEmpty
                            ? layer.imageUrl!
                            : layer.imageUrl!.split('/').last),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () async {
                  final result = await showDialog<DriveFile>(
                    context: context,
                    builder: (context) => DrivePage(
                      account: account,
                      selectFile: true,
                      type: FileType.image,
                    ),
                  );
                  if (!context.mounted || result == null) return;
                  final file = result;
                  if (!file.type.startsWith('image/')) {
                    return;
                  }
                  updateLayer(
                    index,
                    layer.copyWith(imageId: file.id, imageUrl: file.url),
                  );
                },
              ),
              commonImageLayerEditor(layer, index),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.misskey.watermarkEditor_.repeat),
                value: layer.repeat,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(repeat: value)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.misskey.watermarkEditor_.cover),
                value: layer.cover,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(cover: value)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(t.misskey.watermarkEditor_.preserveBoundingRect),
                value: !layer.noBoundingBoxExpansion,
                onChanged: (value) => updateLayer(
                  index,
                  layer.copyWith(noBoundingBoxExpansion: !value),
                ),
              ),
            ],
          );
        case WatermarkLayerType.qr:
          return Column(
            children: [
              TextFormField(
                key: ValueKey('qr-${layer.id}'),
                initialValue: layer.data,
                decoration: InputDecoration(
                  labelText: t.misskey.watermarkEditor_.text,
                  helperText: t.misskey.watermarkEditor_.leaveBlankToAccountUrl,
                ),
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(data: value)),
              ),
              commonImageLayerEditor(layer, index),
            ],
          );
        case WatermarkLayerType.stripe:
          return Column(
            children: [
              slider(
                label: t.misskey.watermarkEditor_.stripeFrequency,
                value: layer.frequency,
                min: 1,
                max: 30,
                divisions: 290,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(frequency: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.stripeWidth,
                value: layer.threshold,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(threshold: value)),
              ),
              slider(
                label: t.misskey.watermarkEditor_.angle,
                value: layer.angle,
                min: -1,
                max: 1,
                divisions: 200,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(angle: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.opacity,
                value: layer.opacity,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(opacity: value)),
              ),
              colorEditor(layer, index),
            ],
          );
        case WatermarkLayerType.polkadot:
          return Column(
            children: [
              slider(
                label: t.misskey.watermarkEditor_.angle,
                value: layer.angle,
                min: -1,
                max: 1,
                divisions: 200,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(angle: value)),
              ),
              slider(
                label: t.misskey.watermarkEditor_.scale,
                value: layer.scale,
                min: 0,
                max: 10,
                divisions: 100,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(scale: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.polkadotMainDotRadius,
                value: layer.majorRadius,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(majorRadius: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.polkadotMainDotOpacity,
                value: layer.majorOpacity,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(majorOpacity: value)),
              ),
              slider(
                label: t.misskey.watermarkEditor_.polkadotSubDotDivisions,
                value: layer.minorDivisions,
                min: 0,
                max: 16,
                divisions: 16,
                format: (value) => value.round().toString(),
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(minorDivisions: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.polkadotSubDotRadius,
                value: layer.minorRadius,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(minorRadius: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.polkadotSubDotOpacity,
                value: layer.minorOpacity,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(minorOpacity: value)),
              ),
              colorEditor(layer, index),
            ],
          );
        case WatermarkLayerType.checker:
          return Column(
            children: [
              slider(
                label: t.misskey.watermarkEditor_.angle,
                value: layer.angle,
                min: -1,
                max: 1,
                divisions: 200,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(angle: value)),
              ),
              slider(
                label: t.misskey.watermarkEditor_.scale,
                value: layer.scale,
                min: 0,
                max: 10,
                divisions: 100,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(scale: value)),
              ),
              percentSlider(
                label: t.misskey.watermarkEditor_.opacity,
                value: layer.opacity,
                min: 0,
                max: 1,
                onChanged: (value) =>
                    updateLayer(index, layer.copyWith(opacity: value)),
              ),
              colorEditor(layer, index),
            ],
          );
      }
    }

    final controls = ListView(
      padding: const EdgeInsets.only(bottom: 96.0),
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(t.misskey.watermarkEditor_.tip),
        ),
        if (args.presetEditMode)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextFormField(
              initialValue: presetName.value,
              decoration: InputDecoration(labelText: t.misskey.name),
              onChanged: (value) => presetName.value = value,
            ),
          ),
        for (var index = 0; index < layers.value.length; index++)
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            child: ExpansionTile(
              title: Text(_layerTypeLabel(layers.value[index].type)),
              childrenPadding: const EdgeInsets.symmetric(horizontal: 16.0),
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
                const SizedBox(height: 16.0),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: PopupMenuButton<WatermarkLayerType>(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: t.misskey.add,
              onSelected: (type) {
                layers.value = [
                  ...layers.value,
                  _createLayer(type, i?.username ?? 'user'),
                ];
              },
              itemBuilder: (context) => [
                for (final type in WatermarkLayerType.values)
                  PopupMenuItem(
                    value: type,
                    child: Text(_layerTypeLabel(type)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );

    Future<void> chooseSampleImage() async {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null) return;
      imageData.value = await file.readAsBytes();
    }

    final previewContent = baseImage == null || prepared == null
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: AspectRatio(
              aspectRatio: baseImage.width / baseImage.height,
              child: CustomPaint(
                painter: WatermarkPainter(image: baseImage, layers: prepared),
              ),
            ),
          );
    final preview = args.image != null
        ? previewContent
        : Stack(
            children: [
              Positioned.fill(child: previewContent),
              Positioned(
                top: 8.0,
                right: 8.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: '3:2',
                        onPressed: () {
                          imageData.value = createWatermarkSampleImageData();
                        },
                        icon: const Icon(Icons.crop_landscape),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: '2:3',
                        onPressed: () {
                          imageData.value = createWatermarkSampleImageData(
                            width: 1000,
                            height: 1500,
                          );
                        },
                        icon: const Icon(Icons.crop_portrait),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: t.misskey.upload,
                        onPressed: chooseSampleImage,
                        icon: const Icon(Icons.upload),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );

    bool layersAreInitial() {
      if (layers.value.length != args.layers.length) return false;
      for (var index = 0; index < layers.value.length; index++) {
        if (layers.value[index] != args.layers[index]) return false;
      }
      return true;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final unchanged =
            layersAreInitial() && presetName.value == args.presetName;
        if (!args.presetEditMode || unchanged || skipPopConfirmation.value) {
          context.pop(result);
          return;
        }
        final confirmed = await confirm(
          context,
          message: t.misskey.watermarkEditor_.quitWithoutSaveConfirm,
        );
        if (!context.mounted) return;
        if (confirmed) {
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(t.misskey.watermarkEditor_.title)),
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
                  if (args.presetEditMode || args.returnLayers) {
                    skipPopConfirmation.value = true;
                    context.pop(
                      WatermarkEditorResult(
                        layers: List.of(layers.value),
                        presetName: presetName.value,
                      ),
                    );
                    return;
                  }
                  final result = await futureWithDialog(
                    context,
                    renderWatermarkImage(
                      imageData: imageData.value,
                      layers: layers.value,
                      imageLoader: loadImage,
                      avatarLoader: i?.avatarUrl == null
                          ? null
                          : () => loadImage(i!.avatarUrl!.toString()),
                      qrDataFallback: qrDataFallback,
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
