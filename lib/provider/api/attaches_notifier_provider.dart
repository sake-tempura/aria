import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/image_compression_level.dart';
import '../../model/post_file.dart';
import '../../util/compress_image.dart';
import '../../util/compress_video.dart';
import '../../util/edit_image.dart';
import '../../util/multipart_upload.dart';
import '../../util/randomize_filename.dart';
import '../../util/watermark.dart';
import '../account_settings_notifier_provider.dart';
import '../cache_manager_provider.dart';
import '../file_system_provider.dart';
import '../note_notifier_provider.dart';
import '../server_url_notifier_provider.dart';
import 'endpoints_notifier_provider.dart';
import 'i_notifier_provider.dart';
import 'misskey_provider.dart';

part 'attaches_notifier_provider.g.dart';

@riverpod
class AttachesNotifier extends _$AttachesNotifier {
  @override
  List<PostFile> build(
    Account account, {
    String? noteId,
    bool gallery = false,
    bool chat = false,
  }) {
    if (noteId != null) {
      final note = ref.read(noteNotifierProvider(account, noteId));
      return note?.files
              .map((file) => DrivePostFile.fromDriveFile(file))
              .toList() ??
          [];
    }
    if (!gallery && !chat) {
      ref.keepAlive();
    }
    return [];
  }

  bool _isSensitiveForced() {
    final i = ref.read(iNotifierProvider(account)).value;
    return i?.alwaysMarkNsfw == true || i?.policies?.alwaysMarkNsfw == true;
  }

  PostFile _applyForcedSensitive(PostFile file) {
    if (file is LocalPostFile && !file.isSensitive && _isSensitiveForced()) {
      return file.copyWith(isSensitive: true);
    }
    return file;
  }

  void add(PostFile file) {
    final fileIds = state
        .map((file) => file is DrivePostFile ? file.file.id : null)
        .nonNulls;
    if (file is! DrivePostFile || !fileIds.contains(file.file.id)) {
      state = [...state, _applyForcedSensitive(file)];
    }
  }

  void addAll(Iterable<PostFile> files) {
    final fileIds = state
        .map((file) => file is DrivePostFile ? file.file.id : null)
        .nonNulls;
    state = [
      ...state,
      ...files
          .where(
            (file) => file is! DrivePostFile || !fileIds.contains(file.file.id),
          )
          .map(_applyForcedSensitive),
    ];
  }

  void replace(int index, PostFile file) {
    state = [...state.sublist(0, index), file, ...state.sublist(index + 1)];
  }

  void remove(int index) {
    state = [...state.sublist(0, index), ...state.sublist(index + 1)];
  }

  void removeAll() {
    state = [];
  }

  void reorder(int oldIndex, int newIndex) {
    final items = state.toList();
    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);
    state = items;
  }

  final _multipartCancellations = <int, MultipartUploadCancellation>{};
  final _videoCompressionCancellations = <int, VideoCompressionCancellation>{};

  void cancelUpload(int index) {
    _videoCompressionCancellations[index]?.cancel();
    _multipartCancellations[index]?.cancel();
  }

  Future<DriveFile> upload(int index) async {
    final file = state[index];
    switch (file) {
      case LocalPostFile():
        replace(index, file.copyWith(uploading: true));
        final settings = ref.read(accountSettingsNotifierProvider(account));
        final compressionLevel =
            file.compressionLevel ??
            (canCompressVideoType(file.type)
                ? settings.defaultVideoCompressionLevel
                : settings.keepOriginalUploading
                ? ImageCompressionLevel.none
                : settings.defaultImageCompressionLevel);
        final canEditImage = canEditUploadImageType(file.type);
        final defaultWatermarkPreset = settings.watermarkPresets
            .where((preset) => preset.id == settings.defaultWatermarkPresetId)
            .firstOrNull;
        final watermarkLayers = file.watermarkDisabled
            ? null
            : (file.watermarkLayers ?? defaultWatermarkPreset?.layers);
        final i = watermarkLayers != null && watermarkLayers.isNotEmpty
            ? await ref.read(iNotifierProvider(account).future)
            : null;
        final needsWatermark =
            canEditImage &&
            watermarkLayers != null &&
            watermarkLayers.isNotEmpty &&
            (i?.policies?.watermarkAvailable ?? false);
        final needsCompression =
            compressionLevel != ImageCompressionLevel.none &&
            canCompressImageType(file.type);
        final needsVideoCompression =
            compressionLevel != ImageCompressionLevel.none &&
            canCompressVideoType(file.type);
        Uint8List? data;
        var watermarked = false;
        var effectiveType = file.type;
        if (needsWatermark || needsCompression) {
          data = await file.file.readAsBytes();
        }
        if (needsWatermark && data != null) {
          Future<ui.Image?> loadImage(String url) async {
            try {
              final imageFile = await ref
                  .read(cacheManagerProvider)
                  .getSingleFile(url);
              return await decodeUiImage(await imageFile.readAsBytes());
            } catch (_) {
              return null;
            }
          }

          final serverUrl = ref.read(serverUrlNotifierProvider(account.host));
          final rendered = await renderWatermarkImage(
            imageData: data,
            layers: watermarkLayers,
            imageLoader: loadImage,
            avatarLoader: i?.avatarUrl == null
                ? null
                : () => loadImage(i!.avatarUrl!.toString()),
            qrDataFallback: i == null
                ? null
                : serverUrl.replace(path: 'users/${i.id}').toString(),
          );
          if (rendered != null) {
            data = rendered;
            watermarked = true;
            effectiveType = 'image/png';
          }
        }
        CompressedImage? compressedImage;
        if (needsCompression && data != null) {
          compressedImage = await compressImage(
            data,
            effectiveType,
            level: compressionLevel,
          );
        }
        CompressedVideo? compressedVideo;
        if (needsVideoCompression) {
          final videoCancellation = VideoCompressionCancellation();
          _videoCompressionCancellations[index] = videoCancellation;
          try {
            compressedVideo = await compressVideo(
              file.file,
              compressionLevel,
              fileSystem: ref.read(fileSystemProvider),
              cancellation: videoCancellation,
              onProgress: (progress) {
                if (!ref.mounted) return;
                final current = state[index];
                if (current is LocalPostFile) {
                  replace(index, current.copyWith(uploadProgress: progress));
                }
              },
            );
          } catch (error) {
            if (error is VideoCompressionCancelledException) {
              replace(
                index,
                file.copyWith(uploading: false, uploadProgress: null),
              );
              rethrow;
            }
          } finally {
            if (_videoCompressionCancellations[index] == videoCancellation) {
              _videoCompressionCancellations.remove(index);
            }
          }
        }
        final uploadData = compressedImage?.data ?? (watermarked ? data : null);
        final compressedVideoFile = compressedVideo?.file;
        final useOriginalFile =
            uploadData == null && compressedVideoFile == null;
        late final int totalSize;
        late final MultipartChunkReader readChunk;
        if (compressedVideoFile != null) {
          totalSize = await compressedVideoFile.length();
          readChunk = (start, end) =>
              readMultipartFileChunk(compressedVideoFile, start, end);
        } else if (uploadData != null) {
          totalSize = uploadData.length;
          readChunk = multipartChunkReaderFromBytes(uploadData);
        } else {
          totalSize = await file.file.length();
          readChunk = (start, end) =>
              readMultipartFileChunk(file.file, start, end);
        }
        var filename = settings.keepOriginalFilename
            ? file.name
            : randomizeFilename(file.name);
        if (compressedImage != null) {
          filename = replaceImageFileExtension(
            filename,
            compressedImage.extension,
          );
        }
        if (compressedVideo != null) {
          filename = replaceImageFileExtension(filename, '.mp4');
        }
        final cancellation = MultipartUploadCancellation();
        var usesMultipartCancellation = false;
        try {
          final currentUser = ref.read(iNotifierProvider(account)).value;
          final forceSensitive =
              currentUser?.alwaysMarkNsfw == true ||
              currentUser?.policies?.alwaysMarkNsfw == true;
          final request = DriveFilesCreateRequest(
            folderId: settings.uploadFolder,
            name: filename,
            isSensitive: forceSensitive || file.isSensitive,
            comment: file.comment,
            force: true,
          );
          final supportsMultipart =
              totalSize > multipartUploadThresholdBytes &&
              (ref
                      .read(endpointsNotifierProvider(account.host))
                      .value
                      ?.contains('drive/files/create-multipart-upload') ??
                  false);
          if (supportsMultipart) {
            usesMultipartCancellation = true;
            _multipartCancellations[index] = cancellation;
          }
          final driveFile = supportsMultipart
              ? await uploadDriveFileWithMultipart(
                  misskey: ref.read(misskeyProvider(account)),
                  request: request,
                  totalSize: totalSize,
                  readChunk: readChunk,
                  cancellation: cancellation,
                  onProgress: (uploadedBytes, totalBytes) {
                    if (!ref.mounted) return;
                    final current = state[index];
                    if (current is LocalPostFile) {
                      replace(
                        index,
                        current.copyWith(
                          uploadProgress: totalBytes == 0
                              ? null
                              : uploadedBytes / totalBytes,
                        ),
                      );
                    }
                  },
                )
              : compressedVideoFile != null
              ? await ref
                    .read(misskeyProvider(account))
                    .drive
                    .files
                    .create(request, compressedVideoFile)
              : useOriginalFile
              ? await ref
                    .read(misskeyProvider(account))
                    .drive
                    .files
                    .create(request, file.file)
              : await ref
                    .read(misskeyProvider(account))
                    .drive
                    .files
                    .createAsBinary(request, uploadData!);
          replace(index, DrivePostFile.fromDriveFile(driveFile));
          return driveFile;
        } catch (_) {
          replace(index, file.copyWith(uploading: false, uploadProgress: null));
          rethrow;
        } finally {
          if (usesMultipartCancellation &&
              _multipartCancellations[index] == cancellation) {
            _multipartCancellations.remove(index);
          }
          if (compressedVideoFile != null) {
            try {
              final parent = compressedVideoFile.parent;
              if (await parent.exists()) {
                await parent.delete(recursive: true);
              }
            } catch (_) {}
          }
        }
      case DrivePostFile():
        return file.file;
    }
  }

  Future<List<DriveFile>> uploadAll() {
    return Future.wait(List.generate(state.length, upload));
  }
}
