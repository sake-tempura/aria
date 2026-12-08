import 'dart:math';
import 'dart:typed_data';

import 'package:misskey_dart/misskey_dart.dart';

Future<DriveFile> uploadDriveFileWithMultipart({
  required Misskey misskey,
  required DriveFilesCreateRequest request,
  required Uint8List data,
  int? chunkSize,
  void Function(int uploadedBytes, int totalBytes)? onProgress,
}) async {
  final effectiveChunkSize =
      chunkSize ??
      (data.length <= 95 * 1024 * 1024
          ? 10 * 1024 * 1024
          : data.length <= 1024 * 1024 * 1024
          ? 20 * 1024 * 1024
          : 50 * 1024 * 1024);
  final totalParts = max(
    1,
    (data.length + effectiveChunkSize - 1) ~/ effectiveChunkSize,
  );
  final upload = await misskey.drive.files.createMultipartUpload(
    DriveFilesCreateMultipartUploadRequest(
      name: request.name,
      folderId: request.folderId,
      comment: request.comment,
      isSensitive: request.isSensitive,
      force: request.force,
      totalSize: data.length,
      totalParts: totalParts,
    ),
  );
  try {
    final uploadedBytesByPart = <int, int>{};
    void reportProgress() {
      onProgress?.call(
        uploadedBytesByPart.values.fold(0, (sum, bytes) => sum + bytes),
        data.length,
      );
    }

    Future<void> uploadPart(int partNumber) async {
      final start = (partNumber - 1) * effectiveChunkSize;
      final end = min(start + effectiveChunkSize, data.length);
      final part = Uint8List.sublistView(data, start, end);
      Object? lastError;
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          await misskey.drive.files.uploadMultipartPartAsBinary(
            DriveFilesUploadMultipartPartRequest(
              id: upload.id,
              partNumber: partNumber,
            ),
            part,
          );
          uploadedBytesByPart[partNumber] = part.length;
          reportProgress();
          return;
        } catch (error) {
          lastError = error;
        }
      }
      throw lastError ?? StateError('Multipart part upload failed');
    }

    const concurrency = 2;
    for (var startPart = 1; startPart <= totalParts; startPart += concurrency) {
      await Future.wait([
        for (
          var partNumber = startPart;
          partNumber < startPart + concurrency && partNumber <= totalParts;
          partNumber++
        )
          uploadPart(partNumber),
      ]);
    }
    return await misskey.drive.files.completeMultipartUpload(
      DriveFilesMultipartUploadIdRequest(id: upload.id),
    );
  } catch (_) {
    try {
      await misskey.drive.files.abortMultipartUpload(
        DriveFilesMultipartUploadIdRequest(id: upload.id),
      );
    } catch (_) {}
    rethrow;
  }
}
