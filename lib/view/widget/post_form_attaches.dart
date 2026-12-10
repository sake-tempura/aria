import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart' hide Clip;
import 'package:reorderable_grid/reorderable_grid.dart';

import '../../extension/text_style_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/image_compression_level.dart';
import '../../model/post_file.dart';
import '../../provider/account_settings_notifier_provider.dart';
import '../../provider/api/attaches_notifier_provider.dart';
import '../../provider/api/i_notifier_provider.dart';
import '../../provider/api/misskey_provider.dart';
import '../../provider/cache_manager_provider.dart';
import '../../provider/file_system_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../util/compress_image.dart';
import '../../util/compress_video.dart';
import '../../util/edit_image.dart';
import '../../util/future_with_dialog.dart';
import '../dialog/audio_dialog.dart';
import '../dialog/file_caption_edit_dialog.dart';
import '../dialog/image_dialog.dart';
import '../dialog/image_gallery_dialog.dart';
import '../dialog/radio_dialog.dart';
import '../dialog/text_field_dialog.dart';
import '../dialog/video_dialog.dart';
import '../page/image_effect_page.dart';
import '../page/image_frame_page.dart';
import '../page/watermark_page.dart';
import 'post_file_thumbnail.dart';

class const PostFormAttaches({
  super.key,
  required final Account account,
  final String? noteId,
  final bool gallery = false,
  final bool chat = false,
  final double maxCrossAxisExtent = 200.0,
}) extends ConsumerWidget {
  Future<void> _renameFile(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    final result = await showTextFieldDialog(
      ref.context,
      title: Text(t.misskey.renameFile),
      initialText: file.name,
    );
    if (!ref.context.mounted) return;
    if (result != null && result != file.name) {
      switch (file) {
        case DrivePostFile():
          final driveFile = await futureWithDialog(
            ref.context,
            ref
                .read(misskeyProvider(account))
                .drive
                .files
                .update(
                  DriveFilesUpdateRequest(fileId: file.file.id, name: result),
                ),
          );
          if (driveFile != null) {
            ref
                .read(
                  attachesNotifierProvider(
                    account,
                    noteId: noteId,
                    gallery: gallery,
                    chat: chat,
                  ).notifier,
                )
                .replace(index, DrivePostFile.fromDriveFile(driveFile));
          }
        case LocalPostFile():
          ref
              .read(
                attachesNotifierProvider(
                  account,
                  noteId: noteId,
                  gallery: gallery,
                  chat: chat,
                ).notifier,
              )
              .replace(index, file.copyWith(name: result));
      }
    }
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _updateIsSensitive(
    WidgetRef ref,
    int index,
    bool isSensitive,
  ) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    switch (file) {
      case DrivePostFile():
        final driveFile = await futureWithDialog(
          ref.context,
          ref
              .read(misskeyProvider(account))
              .drive
              .files
              .update(
                DriveFilesUpdateRequest(
                  fileId: file.file.id,
                  isSensitive: isSensitive,
                ),
              ),
        );
        if (driveFile != null) {
          ref
              .read(
                attachesNotifierProvider(
                  account,
                  noteId: noteId,
                  gallery: gallery,
                  chat: chat,
                ).notifier,
              )
              .replace(index, DrivePostFile.fromDriveFile(driveFile));
        }
      case LocalPostFile():
        ref
            .read(
              attachesNotifierProvider(
                account,
                noteId: noteId,
                gallery: gallery,
                chat: chat,
              ).notifier,
            )
            .replace(index, file.copyWith(isSensitive: isSensitive));
    }
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _describeFile(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    final result = await showDialog<String>(
      context: ref.context,
      builder: (context) => FileCaptionEditDialog(account: account, file: file),
    );
    if (!ref.context.mounted) return;
    if (result != null && result != file.comment) {
      switch (file) {
        case DrivePostFile():
          final driveFile = await futureWithDialog(
            ref.context,
            ref
                .read(misskeyProvider(account))
                .apiService
                .post<Map<String, dynamic>>('drive/files/update', {
                  'fileId': file.file.id,
                  'comment': result.isNotEmpty ? result : null,
                })
                .then((response) => DriveFile.fromJson(response)),
          );
          if (driveFile != null) {
            ref
                .read(
                  attachesNotifierProvider(
                    account,
                    noteId: noteId,
                    gallery: gallery,
                    chat: chat,
                  ).notifier,
                )
                .replace(index, DrivePostFile.fromDriveFile(driveFile));
          }
        case LocalPostFile():
          ref
              .read(
                attachesNotifierProvider(
                  account,
                  noteId: noteId,
                  gallery: gallery,
                  chat: chat,
                ).notifier,
              )
              .replace(
                index,
                file.copyWith(comment: result.isNotEmpty ? result : null),
              );
      }
    }
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _editImage(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    final data = await switch (file) {
      LocalPostFile(:final file) => file,
      DrivePostFile(:final file) =>
        await ref.read(cacheManagerProvider).getSingleFile(file.url),
    }.readAsBytes();
    if (!ref.context.mounted) return;
    final result = await ref.context.push<Uint8List>(
      '/$account/image',
      extra: data,
    );
    if (!ref.context.mounted) return;
    if (result != null) {
      final tempDirectory = await ref
          .read(fileSystemProvider)
          .systemTempDirectory
          .createTemp();
      final editedName = editedImageFileName(file.name);
      final tempFile = tempDirectory.childFile(editedName);
      await tempFile.writeAsBytes(result);
      ref
          .read(
            attachesNotifierProvider(
              account,
              noteId: noteId,
              gallery: gallery,
              chat: chat,
            ).notifier,
          )
          .replace(
            index,
            LocalPostFile.fromFile(
              tempFile,
              name: editedName,
              isSensitive: file.isSensitive,
              comment: file.comment,
              compressionLevel: file is LocalPostFile
                  ? file.compressionLevel
                  : null,
            ),
          );
    }
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _editImageFrame(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    final data = await switch (file) {
      LocalPostFile(:final file) => file,
      DrivePostFile(:final file) =>
        await ref.read(cacheManagerProvider).getSingleFile(file.url),
    }.readAsBytes();
    if (!ref.context.mounted) return;
    final result = await ref.context.push<Uint8List>(
      '/$account/image/frame',
      extra: ImageFramePageArgs(
        image: data,
        caption: file.comment,
        filename: file.name,
      ),
    );
    if (!ref.context.mounted) return;
    if (result != null) {
      final tempDirectory = await ref
          .read(fileSystemProvider)
          .systemTempDirectory
          .createTemp();
      final editedName = editedImageFileName(file.name);
      final tempFile = tempDirectory.childFile(editedName);
      await tempFile.writeAsBytes(result);
      ref
          .read(
            attachesNotifierProvider(
              account,
              noteId: noteId,
              gallery: gallery,
              chat: chat,
            ).notifier,
          )
          .replace(
            index,
            LocalPostFile.fromFile(
              tempFile,
              name: editedName,
              isSensitive: file.isSensitive,
              comment: file.comment,
              compressionLevel: file is LocalPostFile
                  ? file.compressionLevel
                  : null,
            ),
          );
    }
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  Future<void> _editImageEffect(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    final data = await switch (file) {
      LocalPostFile(:final file) => file,
      DrivePostFile(:final file) =>
        await ref.read(cacheManagerProvider).getSingleFile(file.url),
    }.readAsBytes();
    if (!ref.context.mounted) return;
    final result = await ref.context.push<Uint8List>(
      '/$account/image/effect',
      extra: ImageEffectPageArgs(image: data),
    );
    if (!ref.context.mounted) return;
    if (result != null) {
      final tempDirectory = await ref
          .read(fileSystemProvider)
          .systemTempDirectory
          .createTemp();
      final editedName = editedImageFileName(file.name);
      final tempFile = tempDirectory.childFile(editedName);
      await tempFile.writeAsBytes(result);
      ref
          .read(
            attachesNotifierProvider(
              account,
              noteId: noteId,
              gallery: gallery,
              chat: chat,
            ).notifier,
          )
          .replace(
            index,
            LocalPostFile.fromFile(
              tempFile,
              name: editedName,
              isSensitive: file.isSensitive,
              comment: file.comment,
              compressionLevel: file is LocalPostFile
                  ? file.compressionLevel
                  : null,
              watermarkLayers: file is LocalPostFile
                  ? file.watermarkLayers
                  : null,
              watermarkPresetId: file is LocalPostFile
                  ? file.watermarkPresetId
                  : null,
              watermarkDisabled:
                  file is LocalPostFile && file.watermarkDisabled,
            ),
          );
    }
    if (!ref.context.mounted) return;
    ref.context.pop();
  }

  ImageCompressionLevel _effectiveCompressionLevel(
    WidgetRef ref,
    PostFile file,
  ) {
    if (file case LocalPostFile(:final compressionLevel?)) {
      return compressionLevel;
    }
    final settings = ref.read(accountSettingsNotifierProvider(account));
    if (canCompressVideoType(file.type)) {
      return settings.defaultVideoCompressionLevel;
    }
    return settings.keepOriginalUploading
        ? ImageCompressionLevel.none
        : settings.defaultImageCompressionLevel;
  }

  String _watermarkLabel(WidgetRef ref, PostFile file) {
    final settings = ref.read(accountSettingsNotifierProvider(account));
    if (file case LocalPostFile(
      :final watermarkLayers,
      :final watermarkPresetId,
      :final watermarkDisabled,
    )) {
      if (watermarkDisabled) return t.misskey.none;
      String? presetName(String? presetId) {
        final preset = settings.watermarkPresets
            .where((preset) => preset.id == presetId)
            .firstOrNull;
        if (preset == null) return null;
        return preset.name.trim().isEmpty
            ? '(${t.misskey.noName})'
            : preset.name;
      }

      if (watermarkLayers != null) {
        return watermarkPresetId == null
            ? t.misskey.custom
            : presetName(watermarkPresetId) ?? t.misskey.custom;
      }
      return presetName(settings.defaultWatermarkPresetId) ?? t.misskey.none;
    }
    return t.misskey.none;
  }

  Future<void> _selectWatermark(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    if (file is! LocalPostFile) return;
    final navigator = Navigator.of(ref.context);
    final settings = ref.read(accountSettingsNotifierProvider(account));
    const editValue = '__edit__';
    const noneValue = '__none__';
    final currentValue = file.watermarkDisabled
        ? noneValue
        : file.watermarkPresetId ??
              (file.watermarkLayers != null
                  ? editValue
                  : settings.defaultWatermarkPresetId ?? noneValue);
    final result = await showRadioDialog<String>(
      ref.context,
      title: Text(t.misskey.watermark),
      values: [
        editValue,
        noneValue,
        for (final preset in settings.watermarkPresets) preset.id,
      ],
      initialValue: currentValue,
      titleBuilder: (context, value) => Text(switch (value) {
        editValue => t.misskey.edit,
        noneValue => t.misskey.none,
        _ =>
          settings.watermarkPresets
                      .where((preset) => preset.id == value)
                      .firstOrNull
                      ?.name
                      .trim()
                      .isNotEmpty ==
                  true
              ? settings.watermarkPresets
                    .firstWhere((preset) => preset.id == value)
                    .name
              : '(${t.misskey.noName})',
      }),
    );
    if (!ref.context.mounted || result == null) return;

    LocalPostFile? replacement;
    if (result == noneValue) {
      replacement = file.copyWith(
        watermarkLayers: null,
        watermarkPresetId: null,
        watermarkDisabled: true,
      );
    } else if (result == editValue) {
      final data = await file.file.readAsBytes();
      if (!ref.context.mounted) return;
      final defaultPreset = settings.watermarkPresets
          .where((preset) => preset.id == settings.defaultWatermarkPresetId)
          .firstOrNull;
      final edited = await ref.context.push<WatermarkEditorResult>(
        '/$account/image/watermark',
        extra: WatermarkPageArgs(
          image: data,
          layers: file.watermarkLayers ?? defaultPreset?.layers ?? const [],
          returnLayers: true,
        ),
      );
      if (!ref.context.mounted || edited == null) {
        navigator.pop();
        return;
      }
      replacement = file.copyWith(
        watermarkLayers: edited.layers,
        watermarkPresetId: null,
        watermarkDisabled: edited.layers.isEmpty,
      );
    } else {
      final preset = settings.watermarkPresets
          .where((preset) => preset.id == result)
          .firstOrNull;
      if (preset != null) {
        replacement = file.copyWith(
          watermarkLayers: preset.layers,
          watermarkPresetId: preset.id,
          watermarkDisabled: false,
        );
      }
    }
    if (replacement != null) {
      ref
          .read(
            attachesNotifierProvider(
              account,
              noteId: noteId,
              gallery: gallery,
              chat: chat,
            ).notifier,
          )
          .replace(index, replacement);
    }
    if (!ref.context.mounted) return;
    navigator.pop();
  }

  Future<void> _selectCompressionLevel(WidgetRef ref, int index) async {
    final file = ref.read(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    )[index];
    if (file is! LocalPostFile) return;
    final navigator = Navigator.of(ref.context);
    final settings = ref.read(accountSettingsNotifierProvider(account));
    final currentLevel =
        file.compressionLevel ??
        (canCompressVideoType(file.type)
            ? settings.defaultVideoCompressionLevel
            : settings.keepOriginalUploading
            ? ImageCompressionLevel.none
            : settings.defaultImageCompressionLevel);
    final result = await showRadioDialog<ImageCompressionLevel>(
      ref.context,
      title: Text(t.misskey.compress),
      values: ImageCompressionLevel.values,
      initialValue: currentLevel,
      titleBuilder: (context, value) =>
          Text(imageCompressionLevelDetailedLabel(value)),
    );
    if (!ref.context.mounted) return;
    if (result != null && result != currentLevel) {
      ref
          .read(
            attachesNotifierProvider(
              account,
              noteId: noteId,
              gallery: gallery,
              chat: chat,
            ).notifier,
          )
          .replace(index, file.copyWith(compressionLevel: result));
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final files = ref.watch(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ),
    );
    final uploading = files.any(
      (file) => file is LocalPostFile && file.uploading,
    );
    final watermarkAvailable =
        ref
            .watch(iNotifierProvider(account))
            .value
            ?.policies
            ?.watermarkAvailable ??
        false;

    // ignore: deprecated_member_use
    return MaterialUiCompatibilityBridge(
      child: ReorderableGridView.extent(
        shrinkWrap: true,
        maxCrossAxisExtent: maxCrossAxisExtent,
        physics: const NeverScrollableScrollPhysics(),
        onReorder: (oldIndex, newIndex) => ref
            .read(
              attachesNotifierProvider(
                account,
                noteId: noteId,
                gallery: gallery,
                chat: chat,
              ).notifier,
            )
            .reorder(oldIndex, newIndex),
        itemDragEnable: (_) => !uploading,
        proxyDecorator: (child, _, animation) => AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            final animValue = Curves.easeInOut.transform(animation.value);
            final elevation = lerpDouble(0.0, 6.0, animValue)!;
            return Material(
              elevation: elevation,
              borderRadius: BorderRadius.circular(12.0),
              color: Colors.transparent,
              child: child,
            );
          },
          child: child,
        ),
        children: List.generate(
          files.length,
          (index) => _PostFormAttach(
            key: ValueKey(index),
            account: account,
            index: index,
            noteId: noteId,
            gallery: gallery,
            chat: chat,
            onTap: !uploading
                ? () => showModalBottomSheet<void>(
                    context: context,
                    builder: (context) => ListView(
                      shrinkWrap: true,
                      children: [
                        ListTile(title: Text(files[index].name)),
                        const Divider(height: 0.0),
                        if (files[index].type?.startsWith('image/') ?? false)
                          ListTile(
                            leading: const Icon(Icons.visibility),
                            title: Text(t.aria.showImage),
                            onTap: () => switch (files[index]) {
                              LocalPostFile(:final file) => showImageDialog(
                                context,
                                file: file,
                              ),
                              DrivePostFile(:final file) =>
                                showImageGalleryDialog(context, files: [file]),
                            },
                          ),
                        if (files[index].type?.startsWith('video/') ?? false)
                          ListTile(
                            leading: const Icon(Icons.play_arrow),
                            title: Text(t.aria.playVideo),
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (context) => VideoDialog(
                                url: switch (files[index]) {
                                  DrivePostFile(:final file) => file.url,
                                  _ => null,
                                },
                                file: switch (files[index]) {
                                  LocalPostFile(:final file) => file,
                                  _ => null,
                                },
                                fileName: files[index].name,
                                thumbnailUrl: switch (files[index]) {
                                  DrivePostFile(:final file) =>
                                    file.thumbnailUrl,
                                  _ => null,
                                },
                              ),
                            ),
                          ),
                        if (files[index].type?.startsWith('audio/') ?? false)
                          ListTile(
                            leading: const Icon(Icons.play_arrow),
                            title: Text(t.aria.playAudio),
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (context) => AudioDialog(
                                account: account,
                                url: switch (files[index]) {
                                  DrivePostFile(:final file) => file.url,
                                  _ => null,
                                },
                                file: switch (files[index]) {
                                  LocalPostFile(:final file) => file,
                                  _ => null,
                                },
                                user: switch (files[index]) {
                                  DrivePostFile(:final file) => file.user,
                                  _ => null,
                                },
                                fileName: files[index].name,
                              ),
                            ),
                          ),
                        ListTile(
                          leading: const Icon(Icons.edit),
                          title: Text(t.misskey.renameFile),
                          onTap: () => _renameFile(ref, index),
                        ),
                        if (files[index].isSensitive)
                          ListTile(
                            leading: const Icon(Icons.visibility),
                            title: Text(t.misskey.unmarkAsSensitive),
                            onTap: () => _updateIsSensitive(ref, index, false),
                          )
                        else
                          ListTile(
                            leading: const Icon(Icons.visibility_off),
                            title: Text(t.misskey.markAsSensitive),
                            onTap: () => _updateIsSensitive(ref, index, true),
                          ),
                        ListTile(
                          leading: const Icon(Icons.edit_note),
                          title: Text(t.misskey.describeFile),
                          onTap: () => _describeFile(ref, index),
                        ),
                        if (files[index].type?.startsWith('image/') ?? false)
                          ListTile(
                            leading: const Icon(Icons.crop),
                            title: Text(t.aria.editImage),
                            onTap: () => _editImage(ref, index),
                          ),
                        if (canEditUploadImageType(files[index].type))
                          ListTile(
                            leading: const Icon(Icons.filter_frames),
                            title: Text(t.misskey.frame),
                            onTap: () => _editImageFrame(ref, index),
                          ),
                        if (canEditUploadImageType(files[index].type))
                          ListTile(
                            leading: const Icon(Icons.auto_fix_high),
                            title: Text(t.misskey.imageEffector_.title),
                            onTap: () => _editImageEffect(ref, index),
                          ),
                        if (files[index] is LocalPostFile &&
                            watermarkAvailable &&
                            canEditUploadImageType(files[index].type))
                          ListTile(
                            leading: const Icon(Icons.copyright),
                            title: Text(t.misskey.watermark),
                            trailing: Text(_watermarkLabel(ref, files[index])),
                            onTap: () => _selectWatermark(ref, index),
                          ),
                        if (files[index] is LocalPostFile &&
                            (canCompressImageType(files[index].type) ||
                                canCompressVideoType(files[index].type)))
                          ListTile(
                            leading: const Icon(Icons.compress),
                            title: Text(t.misskey.compress),
                            trailing: Text(
                              imageCompressionLevelLabel(
                                _effectiveCompressionLevel(ref, files[index]),
                              ),
                            ),
                            onTap: () => _selectCompressionLevel(ref, index),
                          ),
                        ListTile(
                          leading: const Icon(Icons.close),
                          title: Text(t.misskey.attachCancel),
                          onTap: () {
                            ref
                                .read(
                                  attachesNotifierProvider(
                                    account,
                                    noteId: noteId,
                                    gallery: gallery,
                                    chat: chat,
                                  ).notifier,
                                )
                                .remove(index);
                            context.pop();
                          },
                        ),
                      ],
                    ),
                    clipBehavior: Clip.hardEdge,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class const _PostFormAttach({
  super.key,
  required final Account account,
  required final int index,
  final String? noteId,
  required final bool gallery,
  required final bool chat,
  final void Function()? onTap,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(
      attachesNotifierProvider(
        account,
        noteId: noteId,
        gallery: gallery,
        chat: chat,
      ).select((files) => files[index]),
    );
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );
    final style = DefaultTextStyle.of(context).style;

    return Card(
      clipBehavior: Clip.hardEdge,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: PostFileThumbnail(file: file, fit: BoxFit.contain),
            ),
            if (file case LocalPostFile(uploading: true, :final uploadProgress))
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (uploadProgress != null)
                    SizedBox(
                      width: 96.0,
                      child: LinearProgressIndicator(value: uploadProgress),
                    )
                  else
                    const CircularProgressIndicator(),
                  IconButton.filled(
                    visualDensity: VisualDensity.compact,
                    tooltip: t.misskey.cancel,
                    onPressed: () => ref
                        .read(
                          attachesNotifierProvider(
                            account,
                            noteId: noteId,
                            gallery: gallery,
                            chat: chat,
                          ).notifier,
                        )
                        .cancelUpload(index),
                    icon: const Icon(Icons.close),
                  ),
                ],
              )
            else if (file case LocalPostFile(uploading: false))
              IconButton.filled(
                color: Theme.of(context).colorScheme.onPrimary,
                onPressed: () => ref
                    .read(
                      attachesNotifierProvider(
                        account,
                        noteId: noteId,
                        gallery: gallery,
                        chat: chat,
                      ).notifier,
                    )
                    .upload(index),
                icon: const Icon(Icons.upload),
              ),
            PositionedDirectional(
              start: 8.0,
              top: 8.0,
              child: DefaultTextStyle.merge(
                style: style.apply(
                  color: colors.accentLighten,
                  fontSizeFactor: 0.8,
                ),
                child: Column(
                  children: [
                    if (file.type?.startsWith('video/') ?? false)
                      if (file case DrivePostFile(
                        file: DriveFile(thumbnailUrl: _?),
                      ))
                        Padding(
                          padding: const EdgeInsets.all(2.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black45,
                              borderRadius: BorderRadius.circular(6.0),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Tooltip(
                                message: t.misskey.video,
                                child: Icon(
                                  Icons.movie,
                                  color: colors.accentLighten,
                                  size: style.lineHeight * 0.8,
                                ),
                              ),
                            ),
                          ),
                        ),
                    if (file.type case 'image/gif' || 'image/apng')
                      Padding(
                        padding: const EdgeInsets.all(2.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(4.0),
                            child: Text('GIF'),
                          ),
                        ),
                      ),
                    if (file case PostFile(:final comment?))
                      if (comment.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.all(2.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.black45,
                              borderRadius: BorderRadius.circular(6.0),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Tooltip(
                                message: comment,
                                child: const Text('ALT'),
                              ),
                            ),
                          ),
                        ),
                    if (file.isSensitive)
                      Padding(
                        padding: const EdgeInsets.all(2.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Tooltip(
                              message: t.misskey.sensitive,
                              child: Icon(
                                Icons.warning_amber,
                                color: colors.warn,
                                size: style.lineHeight * 0.8,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              end: 8.0,
              bottom: 8.0,
              child: Opacity(
                opacity: 0.8,
                child: IconButton(
                  style: IconButton.styleFrom(
                    iconSize: 18.0,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: colors.bg,
                    backgroundColor: colors.fg,
                  ),
                  onPressed: onTap,
                  icon: const Icon(Icons.more_horiz),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
