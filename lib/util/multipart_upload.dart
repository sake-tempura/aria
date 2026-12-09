import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file/file.dart';
import 'package:misskey_dart/misskey_dart.dart';

const multipartUploadThresholdBytes = 95 * 1024 * 1024;
const maxMultipartUploadFileSizeBytes = 2 * 1024 * 1024 * 1024;
const maxMultipartUploadRetries = 10;
const multipartUploadConcurrency = 2;

typedef MultipartChunkReader = Future<Uint8List> Function(int start, int end);

class MultipartUploadCancellation {
  bool _isCancelled = false;

  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }
}

class MultipartUploadCancelledException implements Exception {
  const new();

  @override
  String toString() => 'Multipart upload was cancelled';
}

class MultipartUploadRateLimitException implements Exception {
  const new();

  @override
  String toString() => 'Multipart upload rate limit exceeded';
}

class MultipartUploadFileTooLargeException implements Exception {
  const new();

  @override
  String toString() => 'Multipart upload file is too large';
}

int calculateMultipartChunkSize(int totalSize) {
  if (totalSize <= 95 * 1024 * 1024) {
    return 10 * 1024 * 1024;
  }
  if (totalSize <= 1024 * 1024 * 1024) {
    return 20 * 1024 * 1024;
  }
  return 50 * 1024 * 1024;
}

MultipartChunkReader multipartChunkReaderFromBytes(Uint8List data) {
  return (start, end) async => Uint8List.sublistView(data, start, end);
}

Future<Uint8List> readMultipartFileChunk(File file, int start, int end) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in file.openRead(start, end)) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}

bool _isRateLimited(Object error) {
  return switch (error) {
    MisskeyException(code: 'RATE_LIMIT_EXCEEDED') => true,
    DioException(response: Response(statusCode: 429)) => true,
    _ => false,
  };
}

bool _isRetryable(Object error) {
  if (_isRateLimited(error)) return false;
  return switch (error) {
    MisskeyException(
      kind: MisskeyExceptionKind.client || MisskeyExceptionKind.permission,
    ) =>
      false,
    MisskeyException() => true,
    DioException(response: Response(statusCode: final statusCode?))
        when statusCode >= 400 && statusCode < 500 =>
      false,
    DioException() => true,
    _ => false,
  };
}

Future<DriveFile> uploadDriveFileWithMultipart({
  required Misskey misskey,
  required DriveFilesCreateRequest request,
  required int totalSize,
  required MultipartChunkReader readChunk,
  int? chunkSize,
  Duration retryDelay = const Duration(milliseconds: 500),
  MultipartUploadCancellation? cancellation,
  void Function(int uploadedBytes, int totalBytes)? onProgress,
}) async {
  if (totalSize > maxMultipartUploadFileSizeBytes) {
    throw const MultipartUploadFileTooLargeException();
  }
  final effectiveChunkSize =
      chunkSize ?? calculateMultipartChunkSize(totalSize);
  final totalParts = max(
    1,
    (totalSize + effectiveChunkSize - 1) ~/ effectiveChunkSize,
  );
  final upload = await misskey.drive.files.createMultipartUpload(
    DriveFilesCreateMultipartUploadRequest(
      name: request.name,
      folderId: request.folderId,
      comment: request.comment,
      isSensitive: request.isSensitive,
      force: request.force,
      totalSize: totalSize,
      totalParts: totalParts,
    ),
  );
  try {
    final uploadedBytesByPart = <int, int>{};
    final partQueue = [for (var part = 1; part <= totalParts; part++) part];
    var globalRetryCount = 0;
    var isAborting = false;
    Object? failure;

    void reportProgress() {
      onProgress?.call(
        uploadedBytesByPart.values.fold(0, (sum, bytes) => sum + bytes),
        totalSize,
      );
    }

    Future<void> uploadPart(int partNumber) async {
      if (cancellation?.isCancelled ?? false) {
        throw const MultipartUploadCancelledException();
      }
      final start = (partNumber - 1) * effectiveChunkSize;
      final end = min(start + effectiveChunkSize, totalSize);
      final part = await readChunk(start, end);
      await misskey.drive.files.uploadMultipartPartAsBinary(
        DriveFilesUploadMultipartPartRequest(
          id: upload.id,
          partNumber: partNumber,
        ),
        part,
      );
      uploadedBytesByPart[partNumber] = part.length;
      reportProgress();
    }

    Future<void> worker() async {
      while (!isAborting) {
        if (cancellation?.isCancelled ?? false) {
          failure ??= const MultipartUploadCancelledException();
          isAborting = true;
          return;
        }
        if (partQueue.isEmpty) return;
        final partNumber = partQueue.removeAt(0);
        try {
          await uploadPart(partNumber);
        } catch (error) {
          if (error is MultipartUploadCancelledException) {
            failure ??= error;
            isAborting = true;
            return;
          }
          if (_isRateLimited(error)) {
            failure ??= const MultipartUploadRateLimitException();
            isAborting = true;
            return;
          }
          if (!_isRetryable(error)) {
            failure ??= error;
            isAborting = true;
            return;
          }
          partQueue.insert(0, partNumber);
          globalRetryCount++;
          if (globalRetryCount > maxMultipartUploadRetries) {
            failure ??= error;
            isAborting = true;
            return;
          }
          await Future<void>.delayed(retryDelay);
        }
      }
    }

    reportProgress();
    await Future.wait([
      for (
        var workerIndex = 0;
        workerIndex < min(multipartUploadConcurrency, totalParts);
        workerIndex++
      )
        worker(),
    ]);
    if (cancellation?.isCancelled ?? false) {
      failure ??= const MultipartUploadCancelledException();
    }
    if (failure case final failure?) {
      throw failure;
    }
    if (uploadedBytesByPart.length != totalParts) {
      throw StateError('Multipart upload did not complete all parts');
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
