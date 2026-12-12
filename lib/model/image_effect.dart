enum ImageEffectType {
  checker,
  chromaticAberration,
  colorAdjust,
  colorClamp,
  colorClampAdvanced,
  distort,
  polkadot,
  tearing,
  grayscale,
  invert,
  mirror,
  stripe,
  threshold,
  zoomLines,
  blockNoise,
  fill,
  blur,
  pixelate,
  vignette,
  bloom;

  String get shaderAsset => switch (this) {
    .checker => 'shaders/effects/checker.frag',
    .chromaticAberration => 'shaders/effects/chromatic_aberration.frag',
    .colorAdjust => 'shaders/effects/color_adjust.frag',
    .colorClamp || .colorClampAdvanced => 'shaders/effects/color_clamp.frag',
    .distort => 'shaders/effects/distort.frag',
    .polkadot => 'shaders/effects/polkadot.frag',
    .tearing => 'shaders/effects/tearing.frag',
    .grayscale => 'shaders/effects/grayscale.frag',
    .invert => 'shaders/effects/invert.frag',
    .mirror => 'shaders/effects/mirror.frag',
    .stripe => 'shaders/effects/stripe.frag',
    .threshold => 'shaders/effects/threshold.frag',
    .zoomLines => 'shaders/effects/zoom_lines.frag',
    .blockNoise => 'shaders/effects/block_noise.frag',
    .fill => 'shaders/effects/fill.frag',
    .blur => 'shaders/effects/blur.frag',
    .pixelate => 'shaders/effects/pixelate.frag',
    .vignette => 'shaders/effects/vignette.frag',
    .bloom => 'shaders/effects/bloom.frag',
  };
}

enum ImageEffectParamType { number, numberEnum, boolean, seed, color }

class const ImageEffectParamDef({
  required final String key,
  required final ImageEffectParamType type,
  required final Object defaultValue,
  final double min = 0,
  final double max = 1,
  final double step = 0.01,
  final List<int> enumValues = const [],
});

class const ImageEffectSpec({
  required final ImageEffectType type,
  required final List<ImageEffectParamDef> params,
});

ImageEffectParamDef numberParam(
  String key,
  double defaultValue,
  double min,
  double max, {
  double step = 0.01,
}) {
  return ImageEffectParamDef(
    key: key,
    type: .number,
    defaultValue: defaultValue,
    min: min,
    max: max,
    step: step,
  );
}

ImageEffectParamDef booleanParam(String key, bool defaultValue) {
  return ImageEffectParamDef(
    key: key,
    type: .boolean,
    defaultValue: defaultValue,
  );
}

ImageEffectParamDef colorParam(String key) {
  return ImageEffectParamDef(
    key: key,
    type: .color,
    defaultValue: const <double>[1, 1, 1],
  );
}

ImageEffectParamDef seedParam(String key) {
  return ImageEffectParamDef(
    key: key,
    type: .seed,
    defaultValue: 100,
    max: 10000,
    step: 1,
  );
}

ImageEffectParamDef enumParam(String key, int defaultValue, List<int> values) {
  return ImageEffectParamDef(
    key: key,
    type: .numberEnum,
    defaultValue: defaultValue,
    enumValues: values,
  );
}

const positionParams = [
  ImageEffectParamDef(
    key: 'offsetX',
    type: .number,
    defaultValue: 0.0,
    min: -1,
  ),
  ImageEffectParamDef(
    key: 'offsetY',
    type: .number,
    defaultValue: 0.0,
    min: -1,
  ),
  ImageEffectParamDef(key: 'scaleX', type: .number, defaultValue: 0.5),
  ImageEffectParamDef(key: 'scaleY', type: .number, defaultValue: 0.5),
  ImageEffectParamDef(key: 'ellipse', type: .boolean, defaultValue: false),
  ImageEffectParamDef(key: 'angle', type: .number, defaultValue: 0.0, min: -1),
];

const imageEffectSpecs = <ImageEffectType, ImageEffectSpec>{
  .checker: ImageEffectSpec(
    type: .checker,
    params: [
      ImageEffectParamDef(
        key: 'angle',
        type: .number,
        defaultValue: 0.0,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'scale',
        type: .number,
        defaultValue: 3.0,
        min: 1,
        max: 10,
        step: 0.1,
      ),
      ImageEffectParamDef(
        key: 'color',
        type: .color,
        defaultValue: [1.0, 1.0, 1.0],
      ),
      ImageEffectParamDef(key: 'opacity', type: .number, defaultValue: 0.5),
    ],
  ),
  .chromaticAberration: ImageEffectSpec(
    type: .chromaticAberration,
    params: [
      ImageEffectParamDef(
        key: 'normalize',
        type: .boolean,
        defaultValue: false,
      ),
      ImageEffectParamDef(key: 'amount', type: .number, defaultValue: 0.1),
    ],
  ),
  .colorAdjust: ImageEffectSpec(
    type: .colorAdjust,
    params: [
      ImageEffectParamDef(
        key: 'lightness',
        type: .number,
        defaultValue: 0.0,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'contrast',
        type: .number,
        defaultValue: 1.0,
        max: 4,
      ),
      ImageEffectParamDef(
        key: 'hue',
        type: .number,
        defaultValue: 0.0,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'brightness',
        type: .number,
        defaultValue: 1.0,
        max: 4,
      ),
      ImageEffectParamDef(
        key: 'saturation',
        type: .number,
        defaultValue: 1.0,
        max: 4,
      ),
    ],
  ),
  .colorClamp: ImageEffectSpec(
    type: .colorClamp,
    params: [
      ImageEffectParamDef(key: 'max', type: .number, defaultValue: 1.0),
      ImageEffectParamDef(
        key: 'min',
        type: .number,
        defaultValue: -1.0,
        min: -1,
        max: 0,
      ),
    ],
  ),
  .colorClampAdvanced: ImageEffectSpec(
    type: .colorClampAdvanced,
    params: [
      ImageEffectParamDef(key: 'rMax', type: .number, defaultValue: 1.0),
      ImageEffectParamDef(
        key: 'rMin',
        type: .number,
        defaultValue: -1.0,
        min: -1,
        max: 0,
      ),
      ImageEffectParamDef(key: 'gMax', type: .number, defaultValue: 1.0),
      ImageEffectParamDef(
        key: 'gMin',
        type: .number,
        defaultValue: -1.0,
        min: -1,
        max: 0,
      ),
      ImageEffectParamDef(key: 'bMax', type: .number, defaultValue: 1.0),
      ImageEffectParamDef(
        key: 'bMin',
        type: .number,
        defaultValue: -1.0,
        min: -1,
        max: 0,
      ),
    ],
  ),
  .distort: ImageEffectSpec(
    type: .distort,
    params: [
      ImageEffectParamDef(
        key: 'direction',
        type: .numberEnum,
        defaultValue: 1,
        enumValues: [0, 1],
      ),
      ImageEffectParamDef(
        key: 'phase',
        type: .number,
        defaultValue: 0.0,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'frequency',
        type: .number,
        defaultValue: 30.0,
        max: 100,
        step: 0.1,
      ),
      ImageEffectParamDef(key: 'strength', type: .number, defaultValue: 0.05),
    ],
  ),
  .polkadot: ImageEffectSpec(
    type: .polkadot,
    params: [
      ImageEffectParamDef(
        key: 'angle',
        type: .number,
        defaultValue: 0.0,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'scale',
        type: .number,
        defaultValue: 3.0,
        min: 1,
        max: 10,
        step: 0.1,
      ),
      ImageEffectParamDef(key: 'majorRadius', type: .number, defaultValue: 0.1),
      ImageEffectParamDef(
        key: 'majorOpacity',
        type: .number,
        defaultValue: 0.75,
      ),
      ImageEffectParamDef(
        key: 'minorDivisions',
        type: .number,
        defaultValue: 4.0,
        max: 16,
        step: 1,
      ),
      ImageEffectParamDef(
        key: 'minorRadius',
        type: .number,
        defaultValue: 0.25,
      ),
      ImageEffectParamDef(
        key: 'minorOpacity',
        type: .number,
        defaultValue: 0.5,
      ),
      ImageEffectParamDef(
        key: 'color',
        type: .color,
        defaultValue: [1.0, 1.0, 1.0],
      ),
    ],
  ),
  .tearing: ImageEffectSpec(
    type: .tearing,
    params: [
      ImageEffectParamDef(
        key: 'amount',
        type: .number,
        defaultValue: 3.0,
        min: 1,
        max: 100,
        step: 1,
      ),
      ImageEffectParamDef(
        key: 'strength',
        type: .number,
        defaultValue: 0.05,
        min: -1,
      ),
      ImageEffectParamDef(key: 'size', type: .number, defaultValue: 0.2),
      ImageEffectParamDef(
        key: 'channelShift',
        type: .number,
        defaultValue: 0.5,
        max: 10,
      ),
      ImageEffectParamDef(
        key: 'seed',
        type: .seed,
        defaultValue: 100,
        max: 10000,
        step: 1,
      ),
    ],
  ),
  .grayscale: ImageEffectSpec(
    type: .grayscale,
    params: [
      ImageEffectParamDef(key: 'strength', type: .number, defaultValue: 1.0),
    ],
  ),
  .invert: ImageEffectSpec(
    type: .invert,
    params: [
      ImageEffectParamDef(key: 'r', type: .boolean, defaultValue: true),
      ImageEffectParamDef(key: 'g', type: .boolean, defaultValue: true),
      ImageEffectParamDef(key: 'b', type: .boolean, defaultValue: true),
    ],
  ),
  .mirror: ImageEffectSpec(
    type: .mirror,
    params: [
      ImageEffectParamDef(
        key: 'h',
        type: .numberEnum,
        defaultValue: -1,
        enumValues: [-1, 0, 1],
      ),
      ImageEffectParamDef(
        key: 'v',
        type: .numberEnum,
        defaultValue: 0,
        enumValues: [-1, 0, 1],
      ),
    ],
  ),
  .stripe: ImageEffectSpec(
    type: .stripe,
    params: [
      ImageEffectParamDef(
        key: 'angle',
        type: .number,
        defaultValue: 0.5,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'frequency',
        type: .number,
        defaultValue: 10.0,
        min: 1,
        max: 30,
        step: 0.1,
      ),
      ImageEffectParamDef(key: 'threshold', type: .number, defaultValue: 0.1),
      ImageEffectParamDef(
        key: 'color',
        type: .color,
        defaultValue: [1.0, 1.0, 1.0],
      ),
      ImageEffectParamDef(key: 'opacity', type: .number, defaultValue: 0.5),
    ],
  ),
  .threshold: ImageEffectSpec(
    type: .threshold,
    params: [
      ImageEffectParamDef(key: 'r', type: .number, defaultValue: 0.5),
      ImageEffectParamDef(key: 'g', type: .number, defaultValue: 0.5),
      ImageEffectParamDef(key: 'b', type: .number, defaultValue: 0.5),
    ],
  ),
  .zoomLines: ImageEffectSpec(
    type: .zoomLines,
    params: [
      ImageEffectParamDef(key: 'x', type: .number, defaultValue: 0.0, min: -1),
      ImageEffectParamDef(key: 'y', type: .number, defaultValue: 0.0, min: -1),
      ImageEffectParamDef(
        key: 'frequency',
        type: .number,
        defaultValue: 5.0,
        max: 15,
        step: 0.1,
      ),
      ImageEffectParamDef(key: 'density', type: .number, defaultValue: 0.5),
      ImageEffectParamDef(
        key: 'outlineThickness',
        type: .number,
        defaultValue: 0.25,
      ),
      ImageEffectParamDef(key: 'maskSize', type: .number, defaultValue: 0.5),
    ],
  ),
  .blockNoise: ImageEffectSpec(
    type: .blockNoise,
    params: [
      ImageEffectParamDef(
        key: 'amount',
        type: .number,
        defaultValue: 50.0,
        min: 1,
        max: 100,
        step: 1,
      ),
      ImageEffectParamDef(
        key: 'strength',
        type: .number,
        defaultValue: 0.05,
        min: -1,
      ),
      ImageEffectParamDef(
        key: 'width',
        type: .number,
        defaultValue: 0.05,
        min: 0.01,
      ),
      ImageEffectParamDef(
        key: 'height',
        type: .number,
        defaultValue: 0.01,
        min: 0.01,
      ),
      ImageEffectParamDef(
        key: 'channelShift',
        type: .number,
        defaultValue: 0.0,
        max: 10,
      ),
      ImageEffectParamDef(
        key: 'seed',
        type: .seed,
        defaultValue: 100,
        max: 10000,
        step: 1,
      ),
    ],
  ),
  .fill: ImageEffectSpec(
    type: .fill,
    params: [
      ...positionParams,
      ImageEffectParamDef(
        key: 'color',
        type: .color,
        defaultValue: [1.0, 1.0, 1.0],
      ),
      ImageEffectParamDef(key: 'opacity', type: .number, defaultValue: 1.0),
    ],
  ),
  .blur: ImageEffectSpec(
    type: .blur,
    params: [
      ...positionParams,
      ImageEffectParamDef(
        key: 'radius',
        type: .number,
        defaultValue: 0.15,
        max: 0.3,
      ),
    ],
  ),
  .pixelate: ImageEffectSpec(
    type: .pixelate,
    params: [
      ...positionParams,
      ImageEffectParamDef(
        key: 'strength',
        type: .number,
        defaultValue: 0.2,
        max: 0.5,
      ),
    ],
  ),
  .vignette: ImageEffectSpec(
    type: .vignette,
    params: [
      ImageEffectParamDef(key: 'strength', type: .number, defaultValue: 0.7),
      ImageEffectParamDef(key: 'radius', type: .number, defaultValue: 0.5),
    ],
  ),
  .bloom: ImageEffectSpec(
    type: .bloom,
    params: [
      ImageEffectParamDef(key: 'threshold', type: .number, defaultValue: 0.5),
      ImageEffectParamDef(key: 'strength', type: .number, defaultValue: 0.7),
      ImageEffectParamDef(
        key: 'radius',
        type: .number,
        defaultValue: 0.05,
        min: 0.01,
        max: 0.25,
        step: 0.005,
      ),
      ImageEffectParamDef(
        key: 'additiveBlend',
        type: .boolean,
        defaultValue: false,
      ),
    ],
  ),
};

class const ImageEffectLayer({
  required final String id,
  required final ImageEffectType type,
  final Map<String, Object?> params = const {},
});

Map<String, Object?> defaultImageEffectParams(ImageEffectType type) {
  return {
    for (final param in imageEffectSpecs[type]!.params)
      param.key: switch (param.defaultValue) {
        final List<double> color => List<double>.of(color),
        final value => value,
      },
  };
}

ImageEffectLayer createImageEffectLayer(String id, ImageEffectType type) {
  return ImageEffectLayer(
    id: id,
    type: type,
    params: defaultImageEffectParams(type),
  );
}

ImageEffectLayer copyImageEffectLayer(
  ImageEffectLayer layer, {
  Map<String, Object?>? params,
}) {
  return ImageEffectLayer(
    id: layer.id,
    type: layer.type,
    params: params ?? Map<String, Object?>.of(layer.params),
  );
}
