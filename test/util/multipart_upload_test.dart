import 'dart:convert';
import 'dart:typed_data';

import 'package:aria/util/multipart_upload.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

class _FakeMultipartAdapter implements HttpClientAdapter {
  final Map<int, int> partAttempts = <int, int>{};
  int createCount = 0;
  int completeCount = 0;
  int abortCount = 0;
  Set<int> failPartOnce = <int>{};
  Set<int> alwaysFailPartWithClientError = <int>{};
  Set<int> rateLimitPart = <int>{};
  bool delayParts = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    final path = options.uri.path;
    if (path.endsWith('/drive/files/create-multipart-upload')) {
      createCount++;
      return _json({
        'id': 'upload-id',
        'expiresAt': DateTime.now()
            .add(const Duration(hours: 1))
            .toUtc()
            .toIso8601String(),
      });
    }
    if (path.endsWith('/drive/files/upload-multipart-part')) {
      final partNumber = partAttempts.length + 1;
      final requestedPart = _partNumber(options) ?? partNumber;
      partAttempts[requestedPart] = (partAttempts[requestedPart] ?? 0) + 1;
      if (delayParts) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      if (rateLimitPart.contains(requestedPart)) {
        return _error(
          statusCode: 429,
          code: 'RATE_LIMIT_EXCEEDED',
          kind: 'client',
        );
      }
      if (alwaysFailPartWithClientError.contains(requestedPart)) {
        return _error(
          statusCode: 400,
          code: 'INVALID_PART_NUMBER',
          kind: 'client',
        );
      }
      if (failPartOnce.remove(requestedPart)) {
        return _error(statusCode: 500, code: 'INTERNAL_ERROR', kind: 'server');
      }
      return _json({
        'id': 'upload-id',
        'partNumber': requestedPart,
        'etag': 'etag-$requestedPart',
      });
    }
    if (path.endsWith('/drive/files/complete-multipart-upload')) {
      completeCount++;
      return _json({
        'id': 'drive-file-id',
        'createdAt': '2024-01-01T00:00:00.000Z',
        'name': 'test.bin',
        'type': 'application/octet-stream',
        'md5': 'md5',
        'size': 30,
        'isSensitive': false,
        'properties': <String, dynamic>{},
        'url': 'https://example.com/files/drive-file-id',
      });
    }
    if (path.endsWith('/drive/files/abort-multipart-upload')) {
      abortCount++;
      return _json(<String, dynamic>{}, statusCode: 204);
    }
    return _error(statusCode: 404, code: 'UNKNOWN_ENDPOINT', kind: 'client');
  }

  int? _partNumber(RequestOptions options) {
    final data = options.data;
    if (data is FormData) {
      final field = data.fields.firstWhere(
        (field) => field.key == 'partNumber',
        orElse: () => const MapEntry('partNumber', ''),
      );
      return int.tryParse(field.value);
    }
    return null;
  }

  ResponseBody _json(Map<String, dynamic> json, {int statusCode = 200}) {
    return ResponseBody.fromString(
      jsonEncode(json),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  ResponseBody _error({
    required int statusCode,
    required String code,
    required String kind,
  }) {
    return _json({
      'error': {'id': 'error-id', 'code': code, 'message': code, 'kind': kind},
    }, statusCode: statusCode);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeMultipartAdapter adapter;
  late Misskey misskey;

  setUp(() {
    adapter = _FakeMultipartAdapter();
    misskey = Misskey(
      token: 'token',
      serverUrl: Uri.parse('https://example.com'),
      dio: Dio()..httpClientAdapter = adapter,
    );
  });

  Uint8List data(int length) =>
      Uint8List.fromList(List.generate(length, (index) => index % 251));

  Future<DriveFile> upload({
    int totalSize = 30,
    MultipartUploadCancellation? cancellation,
    void Function(int uploadedBytes, int totalBytes)? onProgress,
  }) {
    final bytes = data(totalSize);
    return uploadDriveFileWithMultipart(
      misskey: misskey,
      request: const DriveFilesCreateRequest(name: 'test.bin'),
      totalSize: totalSize,
      readChunk: multipartChunkReaderFromBytes(bytes),
      chunkSize: 10,
      retryDelay: Duration.zero,
      cancellation: cancellation,
      onProgress: onProgress,
    );
  }

  test('multipart upload sends all parts and reports byte progress', () async {
    final progress = <(int, int)>[];
    final file = await upload(
      onProgress: (uploaded, total) => progress.add((uploaded, total)),
    );

    expect(file.id, 'drive-file-id');
    expect(adapter.createCount, 1);
    expect(adapter.completeCount, 1);
    expect(adapter.abortCount, 0);
    expect(adapter.partAttempts[1], 1);
    expect(adapter.partAttempts[2], 1);
    expect(adapter.partAttempts[3], 1);
    expect(progress.first, (0, 30));
    expect(progress.last, (30, 30));
  });

  test(
    'server failures are retried without re-uploading completed parts',
    () async {
      adapter.failPartOnce = {1};
      await upload();

      expect(adapter.partAttempts[1], 2);
      expect(adapter.partAttempts[2], 1);
      expect(adapter.partAttempts[3], 1);
      expect(adapter.completeCount, 1);
      expect(adapter.abortCount, 0);
    },
  );

  test('client failures are not retried and abort the upload', () async {
    adapter.alwaysFailPartWithClientError = {1};

    await expectLater(upload(), throwsA(isA<MisskeyException>()));

    expect(adapter.partAttempts[1], 1);
    expect(adapter.completeCount, 0);
    expect(adapter.abortCount, 1);
  });

  test('rate limit failures abort immediately', () async {
    adapter.rateLimitPart = {1};

    await expectLater(
      upload(),
      throwsA(isA<MultipartUploadRateLimitException>()),
    );

    expect(adapter.partAttempts[1], 1);
    expect(adapter.completeCount, 0);
    expect(adapter.abortCount, 1);
  });

  test('cancellation aborts without completing the upload', () async {
    final cancellation = MultipartUploadCancellation()..cancel();

    await expectLater(
      upload(cancellation: cancellation),
      throwsA(isA<MultipartUploadCancelledException>()),
    );

    expect(adapter.partAttempts, isEmpty);
    expect(adapter.completeCount, 0);
    expect(adapter.abortCount, 1);
  });

  test('cancellation after progress aborts without completing', () async {
    final cancellation = MultipartUploadCancellation();

    await expectLater(
      upload(
        cancellation: cancellation,
        onProgress: (uploadedBytes, totalBytes) {
          if (uploadedBytes > 0) {
            cancellation.cancel();
          }
        },
      ),
      throwsA(isA<MultipartUploadCancelledException>()),
    );

    expect(adapter.completeCount, 0);
    expect(adapter.abortCount, 1);
  });

  test('files over the multipart maximum are rejected before upload', () async {
    await expectLater(
      uploadDriveFileWithMultipart(
        misskey: misskey,
        request: const DriveFilesCreateRequest(name: 'test.bin'),
        totalSize: maxMultipartUploadFileSizeBytes + 1,
        readChunk: (start, end) async => Uint8List(0),
      ),
      throwsA(isA<MultipartUploadFileTooLargeException>()),
    );

    expect(adapter.createCount, 0);
    expect(adapter.partAttempts, isEmpty);
  });

  test('chunk size follows the Tempura thresholds', () {
    expect(calculateMultipartChunkSize(95 * 1024 * 1024), 10 * 1024 * 1024);
    expect(calculateMultipartChunkSize(95 * 1024 * 1024 + 1), 20 * 1024 * 1024);
    expect(calculateMultipartChunkSize(1024 * 1024 * 1024), 20 * 1024 * 1024);
    expect(
      calculateMultipartChunkSize(1024 * 1024 * 1024 + 1),
      50 * 1024 * 1024,
    );
  });
}
