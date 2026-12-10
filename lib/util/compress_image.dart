import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image/image.dart';

import '../i18n/strings.g.dart';
import '../model/image_compression_level.dart';

const _compressTypeMap = {
  'image/jpeg': (quality: 85, format: CompressFormat.webp),
  'image/png': (quality: 85, format: CompressFormat.webp),
  'image/webp': (quality: 85, format: CompressFormat.webp),
  'image/svg+xml': (quality: 85, format: CompressFormat.webp),
  'image/tiff': (quality: 85, format: CompressFormat.webp),
  'image/heic': (quality: 85, format: CompressFormat.webp),
  'image/heif': (quality: 85, format: CompressFormat.webp),
};

class const CompressedImage({
  required final Uint8List data,
  required final String extension,
});

bool canCompressImageType(String? type) {
  final fileType = type?.split(';').first;
  return _compressTypeMap.containsKey(fileType);
}

bool _isAnimated(Uint8List image) {
  final gifInfo = GifDecoder().startDecode(image);
  if (gifInfo != null) {
    return gifInfo.numFrames > 1;
  }
  final pngInfo = PngDecoder().startDecode(image);
  if (pngInfo is PngInfo) {
    return pngInfo.isAnimated;
  }
  final webpInfo = WebPDecoder().startDecode(image);
  if (webpInfo != null) {
    return webpInfo.hasAnimation;
  }
  return false;
}

String _extensionForCompressFormat(CompressFormat format) {
  return switch (format) {
    CompressFormat.webp => '.webp',
    CompressFormat.png => '.png',
    _ => '.jpg',
  };
}

class const _FallbackCompressionInput({
  required final Uint8List image,
  required final int quality,
  required final int maxDimension,
});

Uint8List _compressImageFallback(_FallbackCompressionInput input) {
  final decoded = decodeImage(input.image);
  if (decoded == null) {
    throw StateError('Failed to decode image');
  }
  var source = bakeOrientation(decoded);
  if (source.width > input.maxDimension || source.height > input.maxDimension) {
    source = source.width >= source.height
        ? copyResize(
            source,
            width: input.maxDimension,
            interpolation: Interpolation.cubic,
          )
        : copyResize(
            source,
            height: input.maxDimension,
            interpolation: Interpolation.cubic,
          );
  }
  return WebPEncoder(
    exact: false,
    lossless: false,
    quality: input.quality,
  ).encode(source);
}

Future<CompressedImage?> compressImage(
  Uint8List image,
  String? type, {
  ImageCompressionLevel level = ImageCompressionLevel.medium,
}) async {
  final maxDimension = level.maxDimension;
  if (maxDimension == null) return null;
  final fileType = type?.split(';').first;
  final imgConfig = _compressTypeMap[fileType];
  if (imgConfig == null || _isAnimated(image)) {
    return null;
  }
  final extension = _extensionForCompressFormat(imgConfig.format);
  if (defaultTargetPlatform
      case TargetPlatform.android ||
          TargetPlatform.iOS ||
          TargetPlatform.macOS) {
    try {
      final resized = await FlutterImageCompress.compressWithList(
        image,
        minWidth: maxDimension,
        minHeight: maxDimension,
        quality: imgConfig.quality,
        format: imgConfig.format,
      );
      if (fileType case 'image/heic' || 'image/heif' || 'image/webp') {
        return CompressedImage(data: resized, extension: extension);
      }
      if (resized.length < image.length) {
        return CompressedImage(data: resized, extension: extension);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(e.toString());
      }
    }
  } else {
    try {
      final resized = await compute(
        _compressImageFallback,
        _FallbackCompressionInput(
          image: image,
          quality: imgConfig.quality,
          maxDimension: maxDimension,
        ),
      );
      if (fileType case 'image/heic' || 'image/heif' || 'image/webp') {
        return CompressedImage(data: resized, extension: extension);
      }
      if (resized.length < image.length) {
        return CompressedImage(data: resized, extension: extension);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(e.toString());
      }
    }
  }
  return null;
}

String replaceImageFileExtension(String filename, String extension) {
  final baseName = filename.replaceFirst(RegExp(r'\.[^/.]+$'), '');
  return '$baseName$extension';
}

String imageCompressionLevelLabel(ImageCompressionLevel level) {
  return switch (level) {
    ImageCompressionLevel.none => t.misskey.none,
    ImageCompressionLevel.low => t.misskey.low,
    ImageCompressionLevel.medium => t.misskey.medium,
    ImageCompressionLevel.high => t.misskey.high,
  };
}

String imageCompressionLevelDetailedLabel(ImageCompressionLevel level) {
  return switch (level) {
    ImageCompressionLevel.none => t.misskey.none,
    ImageCompressionLevel.low =>
      '${t.misskey.low} (${t.misskey.compression_.quality_.high}; ${t.misskey.compression_.size_.large})',
    ImageCompressionLevel.medium =>
      '${t.misskey.medium} (${t.misskey.compression_.quality_.medium}; ${t.misskey.compression_.size_.medium})',
    ImageCompressionLevel.high =>
      '${t.misskey.high} (${t.misskey.compression_.quality_.low}; ${t.misskey.compression_.size_.small})',
  };
}
