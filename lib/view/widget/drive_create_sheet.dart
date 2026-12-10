import 'package:collection/collection.dart';
import 'package:file/file.dart' as file_pkg;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mime/mime.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/image_compression_level.dart';
import '../../provider/account_settings_notifier_provider.dart';
import '../../provider/api/drive_files_notifier_provider.dart';
import '../../provider/api/drive_folders_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/file_system_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../util/compress_image.dart';
import '../../util/compress_video.dart';
import '../../util/edit_image.dart';
import '../../util/future_with_dialog.dart';
import '../../util/randomize_filename.dart';
import '../../util/watermark.dart';
import '../dialog/message_dialog.dart';
import '../dialog/radio_dialog.dart';
import '../dialog/text_field_dialog.dart';

class const DriveCreateSheet({
  super.key,
  required final Account account,
  required final DriveFolder? folder,
}) extends HookConsumerWidget {
  Future<void> _upload(
    WidgetRef ref,
    ImageCompressionLevel compressionLevel,
    ImageCompressionLevel videoCompressionLevel,
    bool keepOriginalFilename,
    String watermarkSelection,
  ) async {
    final result = await FilePicker.pickFiles(
      type: defaultTargetPlatform == TargetPlatform.iOS
          ? FileType.media
          : FileType.any,
    );
    if (result.isEmpty) return;
    if (!ref.context.mounted) return;
    final settings = ref.read(accountSettingsNotifierProvider(account));
    final selectedPreset = watermarkSelection == '__default__'
        ? settings.watermarkPresets
              .where((preset) => preset.id == settings.defaultWatermarkPresetId)
              .firstOrNull
        : settings.watermarkPresets
              .where((preset) => preset.id == watermarkSelection)
              .firstOrNull;
    final watermarkLayers = watermarkSelection == '__none__'
        ? null
        : selectedPreset?.layers;
    final i = watermarkLayers != null && watermarkLayers.isNotEmpty
        ? await ref.read(iNotifierProvider(account).future)
        : null;
    final serverUrl = ref.read(serverUrlNotifierProvider(account.host));
    if (!ref.context.mounted) return;

    bool mayNeedImageProcessing(String? type) {
      final needsWatermark =
          canEditUploadImageType(type) &&
          watermarkLayers != null &&
          watermarkLayers.isNotEmpty &&
          (i?.policies?.watermarkAvailable ?? false);
      final needsCompression =
          compressionLevel != ImageCompressionLevel.none &&
          canCompressImageType(type);
      return needsWatermark || needsCompression;
    }

    bool mayNeedVideoProcessing(String? type) {
      return videoCompressionLevel != ImageCompressionLevel.none &&
          canCompressVideoType(type);
    }

    Future<({Uint8List data, String? extension})?> preprocessImage(
      Uint8List bytes,
      String? type,
    ) async {
      var data = bytes;
      var effectiveType = type;
      var processed = false;
      if (canEditUploadImageType(type) &&
          watermarkLayers != null &&
          watermarkLayers.isNotEmpty &&
          (i?.policies?.watermarkAvailable ?? false)) {
        final rendered = await renderWatermarkImage(
          imageData: data,
          layers: watermarkLayers,
          qrDataFallback: i == null
              ? null
              : serverUrl.replace(path: 'users/${i.id}').toString(),
          avatarLoader: i?.avatarUrl == null
              ? null
              : () => loadNetworkWatermarkImage(i!.avatarUrl!.toString()),
        );
        if (rendered != null) {
          data = rendered;
          effectiveType = 'image/png';
          processed = true;
        }
      }
      if (compressionLevel != ImageCompressionLevel.none &&
          canCompressImageType(effectiveType)) {
        final compressed = await compressImage(
          data,
          effectiveType,
          level: compressionLevel,
        );
        if (compressed != null) {
          return (data: compressed.data, extension: compressed.extension);
        }
      }
      return processed ? (data: data, extension: null) : null;
    }

    Future<bool> uploadCompressedVideo(
      file_pkg.File localFile,
      String? type,
      String name,
    ) async {
      if (!mayNeedVideoProcessing(type)) return false;
      CompressedVideo? compressed;
      try {
        compressed = await compressVideo(
          localFile,
          videoCompressionLevel,
          fileSystem: ref.read(fileSystemProvider),
        );
      } catch (_) {
        return false;
      }
      if (compressed == null) return false;
      final compressedFile = compressed.file;
      try {
        await ref
            .read(driveFilesNotifierProvider(account, folder?.id).notifier)
            .uploadFile(
              compressedFile,
              name: replaceImageFileExtension(name, '.mp4'),
            );
        return true;
      } finally {
        try {
          final parent = compressedFile.parent;
          if (await parent.exists()) {
            await parent.delete(recursive: true);
          }
        } catch (_) {}
      }
    }

    await futureWithDialog(
      ref.context,
      Future.wait(
        result.map((file) async {
          var name = keepOriginalFilename
              ? file.name
              : randomizeFilename(file.name);
          if (file case PlatformFile(:final path?)) {
            final localFile = ref.read(fileSystemProvider).file(path);
            final type = lookupMimeType(path);
            if (mayNeedImageProcessing(type)) {
              final data = await localFile.readAsBytes();
              final processed = await preprocessImage(data, type);
              if (processed != null) {
                if (processed.extension case final extension?) {
                  name = replaceImageFileExtension(name, extension);
                }
                await ref
                    .read(
                      driveFilesNotifierProvider(account, folder?.id).notifier,
                    )
                    .uploadBinary(processed.data, name: name);
                return;
              }
            }
            if (await uploadCompressedVideo(localFile, type, name)) {
              return;
            }
            await ref
                .read(driveFilesNotifierProvider(account, folder?.id).notifier)
                .uploadFile(localFile, name: name);
          } else {
            final bytes = await file.readAsBytes();
            final type = lookupMimeType(file.name);
            if (mayNeedImageProcessing(type)) {
              final processed = await preprocessImage(bytes, type);
              if (processed != null) {
                if (processed.extension case final extension?) {
                  name = replaceImageFileExtension(name, extension);
                }
                await ref
                    .read(
                      driveFilesNotifierProvider(account, folder?.id).notifier,
                    )
                    .uploadBinary(processed.data, name: name);
                return;
              }
            }
            if (mayNeedVideoProcessing(type)) {
              final fileSystem = ref.read(fileSystemProvider);
              final temporaryDirectory = await fileSystem.systemTempDirectory
                  .createTemp('aria-video-upload');
              try {
                final extension = switch (type) {
                  'video/quicktime' => '.mov',
                  'video/x-matroska' => '.mkv',
                  _ => '.mp4',
                };
                final input = temporaryDirectory.childFile('input$extension');
                await input.writeAsBytes(bytes, flush: true);
                if (await uploadCompressedVideo(input, type, name)) {
                  return;
                }
              } finally {
                try {
                  if (await temporaryDirectory.exists()) {
                    await temporaryDirectory.delete(recursive: true);
                  }
                } catch (_) {}
              }
            }
            await ref
                .read(driveFilesNotifierProvider(account, folder?.id).notifier)
                .uploadBinary(bytes, name: name);
          }
        }),
      ),
    );
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _uploadFromUrl(WidgetRef ref) async {
    final result = await showTextFieldDialog(
      ref.context,
      title: Text(t.misskey.uploadFromUrl),
    );
    if (!ref.context.mounted) return;
    if (result == null) return;
    final url = Uri.tryParse(result.trim());
    if (url == null) {
      await showMessageDialog(ref.context, t.misskey.invalidValue);
      return;
    }
    await futureWithDialog(
      ref.context,
      ref
          .read(driveFilesNotifierProvider(account, folder?.id).notifier)
          .uploadFromUrl(url.toString()),
      message: t.misskey.uploadFromUrlRequested,
    );
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _createFolder(WidgetRef ref) async {
    final name = await showTextFieldDialog(
      ref.context,
      title: Text(t.misskey.createFolder),
    );
    if (!ref.context.mounted) return;
    if (name != null) {
      await futureWithDialog(
        ref.context,
        ref
            .read(driveFoldersNotifierProvider(account, folder?.id).notifier)
            .create(name),
      );
      if (!ref.context.mounted) return;
      ref.context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (
      initialKeepOriginalUploading,
      initialCompressionLevel,
      initialVideoCompressionLevel,
      initialKeepOriginalFilename,
      watermarkPresets,
      defaultWatermarkPresetId,
    ) = ref.watch(
      accountSettingsNotifierProvider(account).select(
        (settings) => (
          settings.keepOriginalUploading,
          settings.defaultImageCompressionLevel,
          settings.defaultVideoCompressionLevel,
          settings.keepOriginalFilename,
          settings.watermarkPresets,
          settings.defaultWatermarkPresetId,
        ),
      ),
    );
    final watermarkAvailable =
        ref
            .watch(iNotifierProvider(account))
            .value
            ?.policies
            ?.watermarkAvailable ??
        false;
    final compressionLevel = useState(
      initialKeepOriginalUploading
          ? ImageCompressionLevel.none
          : initialCompressionLevel,
    );
    final videoCompressionLevel = useState(initialVideoCompressionLevel);
    final keepOriginalFilename = useState(initialKeepOriginalFilename);
    final watermarkSelection = useState('__default__');

    String watermarkPresetLabel(String? id) {
      final preset = watermarkPresets
          .where((preset) => preset.id == id)
          .firstOrNull;
      if (preset == null) return t.misskey.none;
      return preset.name.trim().isEmpty ? '(${t.misskey.noName})' : preset.name;
    }

    String watermarkSelectionLabel() {
      if (watermarkSelection.value == '__default__') {
        return watermarkPresetLabel(defaultWatermarkPresetId);
      }
      if (watermarkSelection.value == '__none__') return t.misskey.none;
      return watermarkPresetLabel(watermarkSelection.value);
    }

    Future<void> selectWatermark() async {
      final result = await showRadioDialog<String>(
        context,
        title: Text(t.misskey.watermark),
        values: [
          '__default__',
          '__none__',
          for (final preset in watermarkPresets) preset.id,
        ],
        initialValue: watermarkSelection.value,
        titleBuilder: (context, value) => Text(
          value == '__default__'
              ? '${t.misskey.defaultPreset} (${watermarkPresetLabel(defaultWatermarkPresetId)})'
              : value == '__none__'
              ? t.misskey.none
              : watermarkPresetLabel(value),
        ),
      );
      if (!context.mounted) return;
      if (result != null) {
        watermarkSelection.value = result;
      }
    }

    Future<void> selectCompressionLevel() async {
      final result = await showRadioDialog<ImageCompressionLevel>(
        context,
        title: Text(t.misskey.compress),
        values: ImageCompressionLevel.values,
        initialValue: compressionLevel.value,
        titleBuilder: (context, value) =>
            Text(imageCompressionLevelDetailedLabel(value)),
      );
      if (!context.mounted) return;
      if (result != null) {
        compressionLevel.value = result;
      }
    }

    Future<void> selectVideoCompressionLevel() async {
      final result = await showRadioDialog<ImageCompressionLevel>(
        context,
        title: Text(t.misskey.compress),
        values: ImageCompressionLevel.values,
        initialValue: videoCompressionLevel.value,
        titleBuilder: (context, value) =>
            Text(imageCompressionLevelDetailedLabel(value)),
      );
      if (!context.mounted) return;
      if (result != null) {
        videoCompressionLevel.value = result;
      }
    }

    return ListView(
      shrinkWrap: true,
      children: [
        if (watermarkAvailable)
          ListTile(
            leading: const Icon(Icons.copyright),
            title: Text(t.misskey.watermark),
            trailing: Text(watermarkSelectionLabel()),
            onTap: selectWatermark,
          ),
        ListTile(
          leading: const Icon(Icons.compress),
          title: Text('${t.misskey.image}: ${t.misskey.compress}'),
          trailing: Text(imageCompressionLevelLabel(compressionLevel.value)),
          onTap: selectCompressionLevel,
        ),
        ListTile(
          leading: const Icon(Icons.compress),
          title: Text('${t.misskey.video}: ${t.misskey.compress}'),
          trailing: Text(
            imageCompressionLevelLabel(videoCompressionLevel.value),
          ),
          onTap: selectVideoCompressionLevel,
        ),
        SwitchListTile(
          title: Text(t.misskey.keepOriginalFilename),
          value: keepOriginalFilename.value,
          onChanged: (value) => keepOriginalFilename.value = value,
        ),
        ListTile(
          leading: const Icon(Icons.upload),
          title: Text(t.misskey.upload),
          onTap: () => _upload(
            ref,
            compressionLevel.value,
            videoCompressionLevel.value,
            keepOriginalFilename.value,
            watermarkSelection.value,
          ),
        ),
        ListTile(
          leading: const Icon(Icons.link),
          title: Text(t.misskey.fromUrl),
          onTap: () => _uploadFromUrl(ref),
        ),
        ListTile(
          leading: const Icon(Icons.folder),
          title: Text(t.misskey.createFolder),
          onTap: () => _createFolder(ref),
        ),
      ],
    );
  }
}
