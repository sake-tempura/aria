import 'package:material_ui/material_ui.dart';

enum ImageFrameFont { sansSerif, serif }

class const ImageFrameLabelParams({
  final bool enabled = false,
  final double scale = 1.0,
  final double padding = 0.2,
  final String textBig = '',
  final String textSmall = '',
  final bool centered = false,
  final bool withQrCode = false,
}) {
  ImageFrameLabelParams copyWith({
    bool? enabled,
    double? scale,
    double? padding,
    String? textBig,
    String? textSmall,
    bool? centered,
    bool? withQrCode,
  }) {
    return ImageFrameLabelParams(
      enabled: enabled ?? this.enabled,
      scale: scale ?? this.scale,
      padding: padding ?? this.padding,
      textBig: textBig ?? this.textBig,
      textSmall: textSmall ?? this.textSmall,
      centered: centered ?? this.centered,
      withQrCode: withQrCode ?? this.withQrCode,
    );
  }
}

class const ImageFrameParams({
  final double borderThickness = 0.05,
  final double borderRadius = 0.0,
  final ImageFrameLabelParams labelTop = const ImageFrameLabelParams(),
  final ImageFrameLabelParams labelBottom = const ImageFrameLabelParams(
    enabled: true,
    textBig: '{year}/{0month}/{0day}',
    textSmall: '{camera_mm}mm   f/{camera_f}   {camera_s}s   ISO{camera_iso}',
    withQrCode: true,
  ),
  final Color backgroundColor = const Color(0xffffffff),
  final Color foregroundColor = const Color(0xff000000),
  final ImageFrameFont font = ImageFrameFont.sansSerif,
}) {
  ImageFrameParams copyWith({
    double? borderThickness,
    double? borderRadius,
    ImageFrameLabelParams? labelTop,
    ImageFrameLabelParams? labelBottom,
    Color? backgroundColor,
    Color? foregroundColor,
    ImageFrameFont? font,
  }) {
    return ImageFrameParams(
      borderThickness: borderThickness ?? this.borderThickness,
      borderRadius: borderRadius ?? this.borderRadius,
      labelTop: labelTop ?? this.labelTop,
      labelBottom: labelBottom ?? this.labelBottom,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      foregroundColor: foregroundColor ?? this.foregroundColor,
      font: font ?? this.font,
    );
  }
}
