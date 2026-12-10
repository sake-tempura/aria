import 'package:aria/model/image_compression_level.dart';
import 'package:aria/util/compress_video.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('supports Tempura video compression input types', () {
    expect(canCompressVideoType('video/mp4'), isTrue);
    expect(canCompressVideoType('video/quicktime'), isTrue);
    expect(canCompressVideoType('video/x-matroska'), isTrue);
    expect(canCompressVideoType('video/webm'), isFalse);
    expect(canCompressVideoType('video/mp4; codecs=avc1'), isTrue);
    expect(canCompressVideoType(null), isFalse);
  });

  test('maps compression levels to x264 quantizers', () {
    expect(videoCompressionQuantizer(ImageCompressionLevel.low), 16);
    expect(videoCompressionQuantizer(ImageCompressionLevel.medium), 29);
    expect(videoCompressionQuantizer(ImageCompressionLevel.high), 41);
  });

  test('builds mp4 compression command while keeping audio', () {
    final args = buildVideoCompressionArguments(
      inputPath: '/tmp/input.mov',
      outputPath: '/tmp/output.mp4',
      level: ImageCompressionLevel.medium,
      reencodeAudio: false,
    );

    expect(args, containsAllInOrder(['-c:v', 'libx264', '-qp', '29']));
    expect(args, containsAllInOrder(['-c:a', 'copy']));
    expect(args, contains('yuv420p'));
    expect(args, contains('+faststart'));
    expect(args.last, '/tmp/output.mp4');
  });

  test('falls back to aac when audio cannot be copied', () {
    final args = buildVideoCompressionArguments(
      inputPath: '/tmp/input.mkv',
      outputPath: '/tmp/output.mp4',
      level: ImageCompressionLevel.high,
      reencodeAudio: true,
    );

    expect(args, containsAllInOrder(['-c:a', 'aac', '-b:a', '128k']));
  });

  test('computes bounded compression progress', () {
    expect(
      videoCompressionProgress(statisticsTimeMs: 5000, durationSeconds: 10),
      0.5,
    );
    expect(
      videoCompressionProgress(statisticsTimeMs: 11000, durationSeconds: 10),
      1.0,
    );
    expect(
      videoCompressionProgress(statisticsTimeMs: 1000, durationSeconds: null),
      0.0,
    );
  });
}
