import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_converter_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_converter_gpl/ffmpeg_session.dart';
import 'package:ffmpeg_kit_flutter_new_converter_gpl/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new_converter_gpl/return_code.dart';
import 'package:file/file.dart';

import '../model/image_compression_level.dart';

const compressibleVideoTypes = {
  'video/mp4',
  'video/quicktime',
  'video/x-matroska',
};

class const CompressedVideo({required final File file});

class VideoCompressionCancellation {
  bool _isCancelled = false;
  int? _sessionId;

  bool get isCancelled => _isCancelled;

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    final sessionId = _sessionId;
    if (sessionId != null) {
      unawaited(FFmpegKit.cancel(sessionId));
    }
  }
}

class VideoCompressionCancelledException implements Exception {
  const new();

  @override
  String toString() => 'Video compression was cancelled';
}

class VideoCompressionFailedException implements Exception {
  const new();

  @override
  String toString() => 'Video compression failed';
}

bool canCompressVideoType(String? type) {
  final fileType = type?.split(';').first;
  return compressibleVideoTypes.contains(fileType);
}

int videoCompressionQuantizer(ImageCompressionLevel level) {
  return switch (level) {
    ImageCompressionLevel.none => 0,
    ImageCompressionLevel.low => 16,
    ImageCompressionLevel.medium => 29,
    ImageCompressionLevel.high => 41,
  };
}

List<String> buildVideoCompressionArguments({
  required String inputPath,
  required String outputPath,
  required ImageCompressionLevel level,
  required bool reencodeAudio,
}) {
  return [
    '-y',
    '-i',
    inputPath,
    '-map',
    '0:v:0',
    '-map',
    '0:a?',
    '-sn',
    '-dn',
    '-c:v',
    'libx264',
    '-qp',
    videoCompressionQuantizer(level).toString(),
    '-preset',
    'medium',
    '-pix_fmt',
    'yuv420p',
    '-movflags',
    '+faststart',
    if (reencodeAudio) ...[
      '-c:a',
      'aac',
      '-b:a',
      '128k',
    ] else ...[
      '-c:a',
      'copy',
    ],
    outputPath,
  ];
}

double videoCompressionProgress({
  required int statisticsTimeMs,
  required double? durationSeconds,
}) {
  final duration = durationSeconds;
  if (duration == null || duration <= 0) return 0.0;
  return (statisticsTimeMs / (duration * 1000)).clamp(0.0, 1.0);
}

Future<double?> _probeDurationSeconds(File file) async {
  try {
    final session = await FFprobeKit.getMediaInformation(file.path);
    final duration = session.getMediaInformation()?.getDuration();
    if (duration == null) return null;
    final seconds = double.tryParse(duration);
    if (seconds == null || seconds <= 0) return null;
    return seconds;
  } catch (_) {
    return null;
  }
}

Future<FFmpegSession> _executeCompression(
  List<String> arguments, {
  required double? durationSeconds,
  required VideoCompressionCancellation? cancellation,
  required void Function(double progress)? onProgress,
}) async {
  final completer = Completer<FFmpegSession>();
  final session = await FFmpegKit.executeWithArgumentsAsync(
    arguments,
    completer.complete,
    null,
    (statistics) {
      onProgress?.call(
        videoCompressionProgress(
          statisticsTimeMs: statistics.getTime(),
          durationSeconds: durationSeconds,
        ),
      );
    },
  );
  cancellation?._sessionId = session.getSessionId();
  if (cancellation?.isCancelled ?? false) {
    unawaited(FFmpegKit.cancel(session.getSessionId()));
  }
  return await completer.future;
}

Future<CompressedVideo?> compressVideo(
  File input,
  ImageCompressionLevel level, {
  required FileSystem fileSystem,
  VideoCompressionCancellation? cancellation,
  void Function(double progress)? onProgress,
}) async {
  if (level == ImageCompressionLevel.none) return null;
  if (!input.existsSync()) return null;
  final durationSeconds = await _probeDurationSeconds(input);
  final temporaryDirectory = await fileSystem.systemTempDirectory.createTemp(
    'aria-video-compress',
  );
  final output = temporaryDirectory.childFile('compressed.mp4');

  Future<bool> execute({required bool reencodeAudio}) async {
    if (await output.exists()) {
      await output.delete();
    }
    final session = await _executeCompression(
      buildVideoCompressionArguments(
        inputPath: input.path,
        outputPath: output.path,
        level: level,
        reencodeAudio: reencodeAudio,
      ),
      durationSeconds: durationSeconds,
      cancellation: cancellation,
      onProgress: onProgress,
    );
    final returnCode = await session.getReturnCode();
    if (ReturnCode.isCancel(returnCode) ||
        (cancellation?.isCancelled ?? false)) {
      throw const VideoCompressionCancelledException();
    }
    if (!ReturnCode.isSuccess(returnCode)) return false;
    return await output.exists() && await output.length() > 0;
  }

  try {
    final copiedAudio = await execute(reencodeAudio: false);
    final succeeded = copiedAudio || await execute(reencodeAudio: true);
    if (!succeeded) {
      throw const VideoCompressionFailedException();
    }
    onProgress?.call(1.0);
    return CompressedVideo(file: output);
  } catch (_) {
    try {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    } catch (_) {}
    rethrow;
  }
}
