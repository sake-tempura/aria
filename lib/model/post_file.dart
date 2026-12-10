import 'package:file/file.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mime/mime.dart';
import 'package:misskey_dart/misskey_dart.dart';

import 'image_compression_level.dart';
import 'watermark.dart';

part 'post_file.freezed.dart';

sealed class PostFile {
  String get name;
  bool get isSensitive;
  String? get comment;
  String? get type;
}

@freezed
class const LocalPostFile({
  required final File file,
  @override required final String name,
  @override final bool isSensitive = false,
  @override final String? comment,
  @override final String? type,
  final ImageCompressionLevel? compressionLevel,
  final List<WatermarkLayer>? watermarkLayers,
  final String? watermarkPresetId,
  final bool watermarkDisabled = false,
  final bool uploading = false,
  final double? uploadProgress,
}) with _$LocalPostFile implements PostFile {
  factory fromFile(
    File file, {
    String? name,
    bool? isSensitive,
    String? comment,
    ImageCompressionLevel? compressionLevel,
    List<WatermarkLayer>? watermarkLayers,
    String? watermarkPresetId,
    bool watermarkDisabled = false,
  }) {
    return LocalPostFile(
      file: file,
      name: name ?? file.basename,
      isSensitive: isSensitive ?? false,
      comment: comment,
      type: lookupMimeType(file.path) ?? 'application/octet-stream',
      compressionLevel: compressionLevel,
      watermarkLayers: watermarkLayers,
      watermarkPresetId: watermarkPresetId,
      watermarkDisabled: watermarkDisabled,
    );
  }
}

@freezed
class const DrivePostFile({
  required final DriveFile file,
  @override required final String name,
  @override final bool isSensitive = false,
  @override final String? comment,
  @override final String? type,
}) with _$DrivePostFile implements PostFile {
  factory fromDriveFile(DriveFile file) {
    return DrivePostFile(
      file: file,
      name: file.name,
      isSensitive: file.isSensitive,
      comment: file.comment,
      type: file.type,
    );
  }
}
