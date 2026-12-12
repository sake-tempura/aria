import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/image_frame.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../util/future_with_dialog.dart';
import '../../util/image_frame.dart';
import '../dialog/color_picker_dialog.dart';

class const ImageFramePageArgs({
  required final Uint8List image,
  final String? caption,
  final String? filename,
});

class const ImageFramePage({
  super.key,
  required final Account account,
  required final ImageFramePageArgs args,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = useState(const ImageFrameParams());
    final imageFuture = useMemoized(() => decodeFrameSourceImage(args.image), [
      args.image,
    ]);
    final image = useFuture(imageFuture).data;
    final variables = useMemoized(
      () => imageFrameTemplateVariables(
        imageData: args.image,
        caption: args.caption,
        filename: args.filename,
      ),
      [args.image, args.caption, args.filename],
    );
    final i = ref.watch(iNotifierProvider(account)).value;
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));
    final usesQr =
        params.value.labelTop.withQrCode || params.value.labelBottom.withQrCode;
    final qrFuture = useMemoized(() {
      if (!usesQr || i == null) return Future<ui.Image?>.value();
      final profileUrl = serverUrl.replace(path: 'users/${i.id}').toString();
      return generateProfileQrImage(
        data: profileUrl,
        color: params.value.foregroundColor,
      ).then<ui.Image?>((image) => image).catchError((_) => null);
    }, [usesQr, i?.id, serverUrl, params.value.foregroundColor]);
    final qrImage = useFuture(qrFuture).data;

    final topBigController = useTextEditingController(
      text: params.value.labelTop.textBig,
    );
    final topSmallController = useTextEditingController(
      text: params.value.labelTop.textSmall,
    );
    final bottomBigController = useTextEditingController(
      text: params.value.labelBottom.textBig,
    );
    final bottomSmallController = useTextEditingController(
      text: params.value.labelBottom.textSmall,
    );

    Future<void> pickColor(bool background) async {
      final result = await showColorPickerDialog(
        context,
        initialColor: background
            ? params.value.backgroundColor
            : params.value.foregroundColor,
        showAlpha: false,
      );
      if (result == null) return;
      params.value = background
          ? params.value.copyWith(backgroundColor: result)
          : params.value.copyWith(foregroundColor: result);
    }

    Widget colorTile({
      required String title,
      required Color color,
      required bool background,
    }) {
      return ListTile(
        title: Text(title),
        trailing: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: const SizedBox(width: 28, height: 28),
        ),
        onTap: () => pickColor(background),
      );
    }

    Widget labelEditor({
      required String title,
      required ImageFrameLabelParams label,
      required TextEditingController bigController,
      required TextEditingController smallController,
      required ImageFrameParams Function(ImageFrameLabelParams) update,
    }) {
      return ExpansionTile(
        title: Text(title),
        initiallyExpanded: label.enabled,
        childrenPadding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.misskey.show),
            value: label.enabled,
            onChanged: (value) =>
                params.value = update(label.copyWith(enabled: value)),
          ),
          Row(
            children: [
              Expanded(child: Text(t.misskey.imageFrameEditor_.labelThickness)),
              Text('${(label.padding * 100).round()}%'),
            ],
          ),
          Slider(
            value: label.padding.clamp(0.01, 0.5),
            min: 0.01,
            max: 0.5,
            divisions: 49,
            onChanged: (value) =>
                params.value = update(label.copyWith(padding: value)),
          ),
          Row(
            children: [
              Expanded(child: Text(t.misskey.imageFrameEditor_.labelScale)),
              Text('${(label.scale * 100).round()}%'),
            ],
          ),
          Slider(
            value: label.scale.clamp(0.5, 2.0),
            min: 0.5,
            max: 2.0,
            divisions: 150,
            onChanged: (value) =>
                params.value = update(label.copyWith(scale: value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.misskey.imageFrameEditor_.centered),
            value: label.centered,
            onChanged: (value) =>
                params.value = update(label.copyWith(centered: value)),
          ),
          TextField(
            controller: bigController,
            decoration: InputDecoration(
              labelText: t.misskey.imageFrameEditor_.captionMain,
            ),
            onChanged: (value) =>
                params.value = update(label.copyWith(textBig: value)),
          ),
          const SizedBox(height: 8.0),
          TextField(
            controller: smallController,
            decoration: InputDecoration(
              labelText: t.misskey.imageFrameEditor_.captionSub,
            ),
            onChanged: (value) =>
                params.value = update(label.copyWith(textSmall: value)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t.misskey.imageFrameEditor_.withQrCode),
            value: label.withQrCode,
            onChanged: (value) =>
                params.value = update(label.copyWith(withQrCode: value)),
          ),
        ],
      );
    }

    final controls = ListView(
      padding: const EdgeInsets.only(bottom: 96.0),
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(t.misskey.imageFrameEditor_.tip),
        ),
        Row(
          children: [
            const SizedBox(width: 16.0),
            Expanded(child: Text(t.misskey.imageFrameEditor_.borderThickness)),
            Text('${(params.value.borderThickness * 100).round()}%'),
            const SizedBox(width: 16.0),
          ],
        ),
        Slider(
          value: params.value.borderThickness.clamp(0.0, 0.2),
          max: 0.2,
          divisions: 20,
          onChanged: (value) =>
              params.value = params.value.copyWith(borderThickness: value),
        ),
        Row(
          children: [
            const SizedBox(width: 16.0),
            Expanded(child: Text(t.misskey.imageFrameEditor_.borderRadius)),
            Text('${(params.value.borderRadius * 100).round()}%'),
            const SizedBox(width: 16.0),
          ],
        ),
        Slider(
          value: params.value.borderRadius.clamp(0.0, 0.2),
          max: 0.2,
          divisions: 20,
          onChanged: (value) =>
              params.value = params.value.copyWith(borderRadius: value),
        ),
        colorTile(
          title: t.misskey.imageFrameEditor_.backgroundColor,
          color: params.value.backgroundColor,
          background: true,
        ),
        colorTile(
          title: t.misskey.imageFrameEditor_.textColor,
          color: params.value.foregroundColor,
          background: false,
        ),
        ListTile(
          title: Text(t.misskey.imageFrameEditor_.font),
          trailing: DropdownButton<ImageFrameFont>(
            value: params.value.font,
            items: [
              DropdownMenuItem(
                value: ImageFrameFont.sansSerif,
                child: Text(t.misskey.imageFrameEditor_.fontSansSerif),
              ),
              DropdownMenuItem(
                value: ImageFrameFont.serif,
                child: Text(t.misskey.imageFrameEditor_.fontSerif),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                params.value = params.value.copyWith(font: value);
              }
            },
          ),
        ),
        labelEditor(
          title: t.misskey.imageFrameEditor_.header,
          label: params.value.labelTop,
          bigController: topBigController,
          smallController: topSmallController,
          update: (label) => params.value.copyWith(labelTop: label),
        ),
        labelEditor(
          title: t.misskey.imageFrameEditor_.footer,
          label: params.value.labelBottom,
          bigController: bottomBigController,
          smallController: bottomSmallController,
          update: (label) => params.value.copyWith(labelBottom: label),
        ),
        ExpansionTile(
          title: Text(t.misskey.imageFrameEditor_.availableVariables),
          children: [
            for (final entry in [
              ('{caption}', t.misskey.imageEditing_.vars_.caption),
              ('{filename}', t.misskey.imageEditing_.vars_.filename),
              (
                '{filename_without_ext}',
                t.misskey.imageEditing_.vars_.filename_without_ext,
              ),
              ('{year}', t.misskey.imageEditing_.vars_.year),
              ('{month}', t.misskey.imageEditing_.vars_.month),
              ('{day}', t.misskey.imageEditing_.vars_.day),
              ('{hour}', t.misskey.imageEditing_.vars_.hour),
              ('{minute}', t.misskey.imageEditing_.vars_.minute),
              ('{second}', t.misskey.imageEditing_.vars_.second),
              (
                '{0month}',
                '${t.misskey.imageEditing_.vars_.month} (${t.misskey.zeroPadding})',
              ),
              (
                '{0day}',
                '${t.misskey.imageEditing_.vars_.day} (${t.misskey.zeroPadding})',
              ),
              (
                '{0hour}',
                '${t.misskey.imageEditing_.vars_.hour} (${t.misskey.zeroPadding})',
              ),
              (
                '{0minute}',
                '${t.misskey.imageEditing_.vars_.minute} (${t.misskey.zeroPadding})',
              ),
              (
                '{0second}',
                '${t.misskey.imageEditing_.vars_.second} (${t.misskey.zeroPadding})',
              ),
              ('{camera_model}', t.misskey.imageEditing_.vars_.camera_model),
              (
                '{camera_lens_model}',
                t.misskey.imageEditing_.vars_.camera_lens_model,
              ),
              ('{camera_mm}', t.misskey.imageEditing_.vars_.camera_mm),
              ('{camera_mm_35}', t.misskey.imageEditing_.vars_.camera_mm_35),
              ('{camera_f}', t.misskey.imageEditing_.vars_.camera_f),
              ('{camera_s}', t.misskey.imageEditing_.vars_.camera_s),
              ('{camera_iso}', t.misskey.imageEditing_.vars_.camera_iso),
              ('{gps_lat}', t.misskey.imageEditing_.vars_.gps_lat),
              ('{gps_long}', t.misskey.imageEditing_.vars_.gps_long),
            ])
              ListTile(
                dense: true,
                title: Text(
                  entry.$1,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                subtitle: Text(entry.$2),
              ),
          ],
        ),
      ],
    );

    final preview = image == null
        ? const Center(child: CircularProgressIndicator())
        : LayoutBuilder(
            builder: (context, constraints) {
              final layout = imageFrameLayout(
                imageWidth: image.width,
                imageHeight: image.height,
                params: params.value,
              );
              return Center(
                child: AspectRatio(
                  aspectRatio: layout.width / layout.height,
                  child: CustomPaint(
                    painter: ImageFramePainter(
                      image: image,
                      params: params.value,
                      variables: variables,
                      qrImage: qrImage,
                    ),
                  ),
                ),
              );
            },
          );

    return Scaffold(
      appBar: AppBar(title: Text(t.misskey.imageFrameEditor_.title)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 840) {
            return Row(
              children: [
                Expanded(child: preview),
                SizedBox(width: 380, child: controls),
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
        onPressed: image == null
            ? null
            : () async {
                final result = await futureWithDialog(context, () async {
                  var exportQrImage = qrImage;
                  if (usesQr && exportQrImage == null && i != null) {
                    try {
                      exportQrImage = await generateProfileQrImage(
                        data: serverUrl
                            .replace(path: 'users/${i.id}')
                            .toString(),
                        color: params.value.foregroundColor,
                      );
                    } catch (_) {
                      // QR generation failure should not prevent framing.
                    }
                  }
                  return await renderImageFrame(
                    imageData: args.image,
                    params: params.value,
                    caption: args.caption,
                    filename: args.filename,
                    qrImage: exportQrImage,
                  );
                }());
                if (!context.mounted) return;
                if (result != null) {
                  context.pop(result);
                }
              },
        child: const Icon(Icons.check),
      ),
    );
  }
}
