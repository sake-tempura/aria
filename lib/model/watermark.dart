// ignore_for_file: unnecessary_type_name_in_constructor

enum WatermarkAlignX {
  left,
  center,
  right;

  static WatermarkAlignX fromName(Object? value) {
    return values.firstWhere(
      (align) => align.name == value,
      orElse: () => WatermarkAlignX.right,
    );
  }
}

enum WatermarkAlignY {
  top,
  center,
  bottom;

  static WatermarkAlignY fromName(Object? value) {
    return values.firstWhere(
      (align) => align.name == value,
      orElse: () => WatermarkAlignY.bottom,
    );
  }
}

enum WatermarkLayerType {
  text,
  image,
  qr,
  stripe,
  polkadot,
  checker;

  static WatermarkLayerType fromName(Object? value) {
    return values.firstWhere(
      (type) => type.name == value,
      orElse: () => WatermarkLayerType.text,
    );
  }
}

class const WatermarkLayer({
  required final String id,
  required final WatermarkLayerType type,
  final String text = '',
  final String? imageUrl,
  final String? imageId,
  final String data = '',
  final bool cover = false,
  final bool repeat = false,
  final bool noBoundingBoxExpansion = false,
  final double scale = 0.3,
  final double angle = 0.0,
  final WatermarkAlignX alignX = WatermarkAlignX.right,
  final WatermarkAlignY alignY = WatermarkAlignY.bottom,
  final double margin = 0.0,
  final double opacity = 0.75,
  final double frequency = 10.0,
  final double threshold = 0.1,
  final double colorR = 1.0,
  final double colorG = 1.0,
  final double colorB = 1.0,
  final double majorRadius = 0.1,
  final double majorOpacity = 0.75,
  final double minorDivisions = 4.0,
  final double minorRadius = 0.25,
  final double minorOpacity = 0.5,
}) {
  factory WatermarkLayer.text(String id, String username) {
    return WatermarkLayer(
      id: id,
      type: WatermarkLayerType.text,
      text: '(c) @$username',
    );
  }

  factory WatermarkLayer.image(String id) {
    return WatermarkLayer(id: id, type: WatermarkLayerType.image);
  }

  factory WatermarkLayer.qr(String id) {
    return WatermarkLayer(id: id, type: WatermarkLayerType.qr, opacity: 1.0);
  }

  factory WatermarkLayer.stripe(String id) {
    return WatermarkLayer(id: id, type: WatermarkLayerType.stripe, angle: 0.5);
  }

  factory WatermarkLayer.polkadot(String id) {
    return WatermarkLayer(
      id: id,
      type: WatermarkLayerType.polkadot,
      angle: 0.5,
      scale: 3.0,
    );
  }

  factory WatermarkLayer.checker(String id) {
    return WatermarkLayer(
      id: id,
      type: WatermarkLayerType.checker,
      angle: 0.5,
      scale: 3.0,
    );
  }

  factory WatermarkLayer.fromJson(Map<String, Object?> json) {
    final align = json['align'];
    return WatermarkLayer(
      id: json['id'] as String? ?? '',
      type: WatermarkLayerType.fromName(json['type']),
      text: json['text'] as String? ?? '',
      imageUrl: json['imageUrl'] as String?,
      imageId: json['imageId'] as String?,
      data: json['data'] as String? ?? '',
      cover: json['cover'] as bool? ?? false,
      repeat: json['repeat'] as bool? ?? false,
      noBoundingBoxExpansion: json['noBoundingBoxExpansion'] as bool? ?? false,
      scale: (json['scale'] as num?)?.toDouble() ?? 0.3,
      angle: (json['angle'] as num?)?.toDouble() ?? 0.0,
      alignX: align is Map
          ? WatermarkAlignX.fromName(align['x'])
          : WatermarkAlignX.right,
      alignY: align is Map
          ? WatermarkAlignY.fromName(align['y'])
          : WatermarkAlignY.bottom,
      margin: align is Map ? (align['margin'] as num?)?.toDouble() ?? 0.0 : 0.0,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 0.75,
      frequency: (json['frequency'] as num?)?.toDouble() ?? 10.0,
      threshold: (json['threshold'] as num?)?.toDouble() ?? 0.1,
      colorR: _colorValue(json['color'], 0),
      colorG: _colorValue(json['color'], 1),
      colorB: _colorValue(json['color'], 2),
      majorRadius: (json['majorRadius'] as num?)?.toDouble() ?? 0.1,
      majorOpacity: (json['majorOpacity'] as num?)?.toDouble() ?? 0.75,
      minorDivisions: (json['minorDivisions'] as num?)?.toDouble() ?? 4.0,
      minorRadius: (json['minorRadius'] as num?)?.toDouble() ?? 0.25,
      minorOpacity: (json['minorOpacity'] as num?)?.toDouble() ?? 0.5,
    );
  }

  static double _colorValue(Object? color, int index) {
    if (color is List && color.length > index && color[index] is num) {
      return (color[index] as num).toDouble().clamp(0.0, 1.0);
    }
    return 1.0;
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'type': type.name,
      if (type == WatermarkLayerType.text) 'text': text,
      if (type == WatermarkLayerType.image) ...{
        'imageUrl': imageUrl,
        'imageId': imageId,
        'cover': cover,
      },
      if (type == WatermarkLayerType.qr) 'data': data,
      if (type == WatermarkLayerType.text ||
          type == WatermarkLayerType.image) ...{
        'repeat': repeat,
        'noBoundingBoxExpansion': noBoundingBoxExpansion,
      },
      if (type == WatermarkLayerType.text ||
          type == WatermarkLayerType.image ||
          type == WatermarkLayerType.qr)
        'align': {'x': alignX.name, 'y': alignY.name, 'margin': margin},
      if (type != WatermarkLayerType.stripe) 'scale': scale,
      'angle': angle,
      'opacity': opacity,
      if (type == WatermarkLayerType.stripe) ...{
        'frequency': frequency,
        'threshold': threshold,
        'color': [colorR, colorG, colorB],
      },
      if (type == WatermarkLayerType.polkadot) ...{
        'majorRadius': majorRadius,
        'majorOpacity': majorOpacity,
        'minorDivisions': minorDivisions,
        'minorRadius': minorRadius,
        'minorOpacity': minorOpacity,
        'color': [colorR, colorG, colorB],
      },
      if (type == WatermarkLayerType.checker) 'color': [colorR, colorG, colorB],
    };
  }

  WatermarkLayer copyWith({
    String? text,
    Object? imageUrl = _sentinel,
    Object? imageId = _sentinel,
    String? data,
    bool? cover,
    bool? repeat,
    bool? noBoundingBoxExpansion,
    double? scale,
    double? angle,
    WatermarkAlignX? alignX,
    WatermarkAlignY? alignY,
    double? margin,
    double? opacity,
    double? frequency,
    double? threshold,
    double? colorR,
    double? colorG,
    double? colorB,
    double? majorRadius,
    double? majorOpacity,
    double? minorDivisions,
    double? minorRadius,
    double? minorOpacity,
  }) {
    return WatermarkLayer(
      id: id,
      type: type,
      text: text ?? this.text,
      imageUrl: imageUrl == _sentinel ? this.imageUrl : imageUrl as String?,
      imageId: imageId == _sentinel ? this.imageId : imageId as String?,
      data: data ?? this.data,
      cover: cover ?? this.cover,
      repeat: repeat ?? this.repeat,
      noBoundingBoxExpansion:
          noBoundingBoxExpansion ?? this.noBoundingBoxExpansion,
      scale: scale ?? this.scale,
      angle: angle ?? this.angle,
      alignX: alignX ?? this.alignX,
      alignY: alignY ?? this.alignY,
      margin: margin ?? this.margin,
      opacity: opacity ?? this.opacity,
      frequency: frequency ?? this.frequency,
      threshold: threshold ?? this.threshold,
      colorR: colorR ?? this.colorR,
      colorG: colorG ?? this.colorG,
      colorB: colorB ?? this.colorB,
      majorRadius: majorRadius ?? this.majorRadius,
      majorOpacity: majorOpacity ?? this.majorOpacity,
      minorDivisions: minorDivisions ?? this.minorDivisions,
      minorRadius: minorRadius ?? this.minorRadius,
      minorOpacity: minorOpacity ?? this.minorOpacity,
    );
  }

  static const _sentinel = Object();

  @override
  bool operator ==(Object other) {
    return other is WatermarkLayer &&
        other.id == id &&
        other.type == type &&
        other.text == text &&
        other.imageUrl == imageUrl &&
        other.imageId == imageId &&
        other.data == data &&
        other.cover == cover &&
        other.repeat == repeat &&
        other.noBoundingBoxExpansion == noBoundingBoxExpansion &&
        other.scale == scale &&
        other.angle == angle &&
        other.alignX == alignX &&
        other.alignY == alignY &&
        other.margin == margin &&
        other.opacity == opacity &&
        other.frequency == frequency &&
        other.threshold == threshold &&
        other.colorR == colorR &&
        other.colorG == colorG &&
        other.colorB == colorB &&
        other.majorRadius == majorRadius &&
        other.majorOpacity == majorOpacity &&
        other.minorDivisions == minorDivisions &&
        other.minorRadius == minorRadius &&
        other.minorOpacity == minorOpacity;
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    text,
    imageUrl,
    imageId,
    data,
    cover,
    repeat,
    noBoundingBoxExpansion,
    scale,
    angle,
    alignX,
    alignY,
    margin,
    opacity,
    frequency,
    threshold,
    colorR,
    colorG,
    colorB,
    majorRadius,
    majorOpacity,
    minorDivisions,
    minorRadius,
    minorOpacity,
  ]);
}

class const WatermarkPreset({
  required final String id,
  required final String name,
  required final List<WatermarkLayer> layers,
}) {
  factory WatermarkPreset.fromJson(Map<String, Object?> json) {
    return WatermarkPreset(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      layers: [
        for (final layer in json['layers'] as List? ?? const [])
          if (layer is Map)
            WatermarkLayer.fromJson(layer.cast<String, Object?>()),
      ],
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'name': name,
      'layers': [for (final layer in layers) layer.toJson()],
    };
  }

  WatermarkPreset copyWith({String? name, List<WatermarkLayer>? layers}) {
    return WatermarkPreset(
      id: id,
      name: name ?? this.name,
      layers: layers ?? this.layers,
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! WatermarkPreset ||
        other.id != id ||
        other.name != name ||
        other.layers.length != layers.length) {
      return false;
    }
    for (var i = 0; i < layers.length; i++) {
      if (other.layers[i] != layers[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(layers));
}
