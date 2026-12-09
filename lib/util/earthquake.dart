class const EarthquakeListEntry({
  required final String title,
  required final String eventId,
  required final String time,
  required final String timeFull,
  required final String location,
  required final String magnitude,
  required final String shindo,
  required final String depth,
  required final String latitude,
  required final String longitude,
  required final String info,
  final String? maxLpgm,
});

String _asString(Object? value, [String fallback = '']) {
  return value is String ? value : fallback;
}

bool _isValidEarthquakeListEntry(Map<Object?, Object?> input) {
  return input['Title'] is String &&
      input['EventID'] is String &&
      input['time'] is String &&
      input['time_full'] is String &&
      input['location'] is String &&
      input['magnitude'] is String &&
      input['shindo'] is String &&
      input['depth'] is String &&
      input['latitude'] is String &&
      input['longitude'] is String &&
      input['info'] is String;
}

EarthquakeListEntry? _normalizeEarthquakeListEntry(Object? value) {
  if (value is! Map) return null;
  final input = value.cast<Object?, Object?>();
  if (_isValidEarthquakeListEntry(input)) {
    return EarthquakeListEntry(
      title: input['Title']! as String,
      eventId: input['EventID']! as String,
      time: input['time']! as String,
      timeFull: input['time_full']! as String,
      location: input['location']! as String,
      magnitude: input['magnitude']! as String,
      shindo: input['shindo']! as String,
      maxLpgm: input['max_lpgm'] as String?,
      depth: input['depth']! as String,
      latitude: input['latitude']! as String,
      longitude: input['longitude']! as String,
      info: input['info']! as String,
    );
  }
  final location = input['location'];
  final time = input['time'];
  final shindo = input['shindo'];
  final magnitude = input['magnitude'];
  final depth = input['depth'];
  if (location is! String ||
      time is! String ||
      (shindo is! String && shindo is! num) ||
      (magnitude is! String && magnitude is! num) ||
      (depth is! String && depth is! num)) {
    return null;
  }
  final timeFull = input['time_full'] is String
      ? input['time_full']! as String
      : time;
  return EarthquakeListEntry(
    title: _asString(input['Title'], '地震情報'),
    eventId: _asString(input['EventID'], 'legacy:$timeFull:$location'),
    time: time,
    timeFull: timeFull,
    location: location,
    magnitude: magnitude.toString(),
    shindo: shindo.toString(),
    maxLpgm: input['max_lpgm'] as String?,
    depth: depth.toString(),
    latitude: _asString(input['latitude']),
    longitude: _asString(input['longitude']),
    info: _asString(input['info']),
  );
}

List<EarthquakeListEntry> extractEarthquakeListEntries(Object? input) {
  if (input is! Map) return const [];
  final map = input.cast<Object?, Object?>();
  final keys =
      map.keys
          .whereType<String>()
          .where((key) => RegExp(r'^No\d+$').hasMatch(key))
          .toList()
        ..sort(
          (a, b) =>
              int.parse(a.substring(2)).compareTo(int.parse(b.substring(2))),
        );
  return keys
      .map((key) => _normalizeEarthquakeListEntry(map[key]))
      .whereType<EarthquakeListEntry>()
      .toList();
}

String normalizeEarthquakeIntensity(String intensity) {
  return intensity
      .trim()
      .replaceAll(RegExp(r'\s+'), '')
      .replaceFirst(RegExp('^震度'), '')
      .replaceAll('弱', '-')
      .replaceAll('強', '+');
}

String formatEarthquakeIntensity(String intensity) {
  final normalized = normalizeEarthquakeIntensity(intensity);
  return switch (normalized) {
    '1' => '1',
    '2' => '2',
    '3' => '3',
    '4' => '4',
    '5-' => '5弱',
    '5+' => '5強',
    '6-' => '6弱',
    '6+' => '6強',
    '7' => '7',
    _ => intensity.isEmpty ? '不明' : intensity,
  };
}

(int, int)? earthquakeIntensityColorValue(String intensityValue) {
  if (intensityValue.trim() == '不明') return (0xff999999, 0xffffffff);
  return switch (normalizeEarthquakeIntensity(intensityValue)) {
    '1' => (0xff6b7878, 0xffffffff),
    '2' => (0xff1e6ee6, 0xffffffff),
    '3' => (0xff32b464, 0xffffffff),
    '4' => (0xffffe05d, 0xff080808),
    '5-' => (0xffffaa13, 0xff080808),
    '5+' => (0xffef700f, 0xff080808),
    '6-' => (0xffe60000, 0xffffffff),
    '6+' => (0xffa00000, 0xffffffff),
    '7' => (0xff5d0090, 0xffffffff),
    _ => null,
  };
}

DateTime parseJstDateTime(String value) {
  if (value.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
  if (RegExp(r'[zZ]|[+-]\d{2}:?\d{2}$').hasMatch(value)) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  final match = RegExp(
    r'^(\d{4})[/-](\d{2})[/-](\d{2})[ T](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,3}))?)?$',
  ).firstMatch(value);
  if (match == null) {
    return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.tryParse(match.group(6) ?? '00') ?? 0;
  final fraction = (match.group(7) ?? '').padRight(3, '0');
  final millisecond = fraction.isEmpty ? 0 : int.parse(fraction);
  return DateTime.utc(
    year,
    month,
    day,
    hour,
    minute,
    second,
    millisecond,
  ).subtract(const Duration(hours: 9));
}

DateTime toJstClock(DateTime dateTime) {
  return dateTime.toUtc().add(const Duration(hours: 9));
}

String formatEarthquakeMagnitude(String magnitude) {
  return RegExp(r'^\d+(\.\d+)?$').hasMatch(magnitude) ? 'M $magnitude' : '-';
}
