enum ImageCompressionLevel(final int wireValue, final int? maxDimension) {
  none(0, null),
  low(1, 2000),
  medium(2, 1500),
  high(3, 1125);

  static ImageCompressionLevel? fromWireValue(Object? value) {
    if (value is! num || value % 1 != 0) return null;
    for (final level in values) {
      if (level.wireValue == value) return level;
    }
    return null;
  }
}
