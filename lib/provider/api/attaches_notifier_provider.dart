import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/image_compression_level.dart';
import '../../model/post_file.dart';
import '../../util/compress_image.dart';
import '../../util/multipart_upload.dart';
import '../../util/randomize_filename.dart';
import '../account_settings_notifier_provider.dart';
import '../note_notifier_provider.dart';
import 'endpoints_notifier_provider.dart';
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

  void add(PostFile file) {
    final fileIds = state
        .map((file) => file is DrivePostFile ? file.file.id : null)
        .nonNulls;
    if (file is! DrivePostFile || !fileIds.contains(file.file.id)) {
      state = [...state, file];
    }
  }

  void addAll(Iterable<PostFile> files) {
    final fileIds = state
        .map((file) => file is DrivePostFile ? file.file.id : null)
        .nonNulls;
    state = [
      ...state,
      ...files.where(
        (file) => file is! DrivePostFile || !fileIds.contains(file.file.id),
      ),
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

  void cancelUpload(int index) {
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
            (settings.keepOriginalUploading
                ? ImageCompressionLevel.none
                : settings.defaultImageCompressionLevel);
        CompressedImage? compressedImage;
        if (compressionLevel != ImageCompressionLevel.none &&
            canCompressImageType(file.type)) {
          final data = await file.file.readAsBytes();
          compressedImage = await compressImage(
            data,
            file.type,
            level: compressionLevel,
          );
        }
        final uploadData = compressedImage?.data;
        final useOriginalFile = uploadData == null;
        final totalSize = useOriginalFile
            ? await file.file.length()
            : uploadData.length;
        final readChunk = useOriginalFile
            ? (int start, int end) =>
                  readMultipartFileChunk(file.file, start, end)
            : multipartChunkReaderFromBytes(uploadData);
        var filename = settings.keepOriginalFilename
            ? file.name
            : randomizeFilename(file.name);
        if (compressedImage != null) {
          filename = replaceImageFileExtension(
            filename,
            compressedImage.extension,
          );
        }
        final cancellation = MultipartUploadCancellation();
        var usesMultipartCancellation = false;
        try {
          final request = DriveFilesCreateRequest(
            folderId: settings.uploadFolder,
            name: filename,
            isSensitive: file.isSensitive,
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
                    .createAsBinary(request, uploadData);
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
        }
      case DrivePostFile():
        return file.file;
    }
  }

  Future<List<DriveFile>> uploadAll() {
    return Future.wait(List.generate(state.length, upload));
  }
}
