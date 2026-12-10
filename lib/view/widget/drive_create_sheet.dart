import 'package:collection/collection.dart';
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
      initialKeepOriginalFilename,
      watermarkPresets,
      defaultWatermarkPresetId,
    ) = ref.watch(
      accountSettingsNotifierProvider(account).select(
        (settings) => (
          settings.keepOriginalUploading,
          settings.defaultImageCompressionLevel,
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
          title: Text(t.misskey.compress),
          trailing: Text(imageCompressionLevelLabel(compressionLevel.value)),
          onTap: selectCompressionLevel,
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
