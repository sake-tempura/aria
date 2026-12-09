import 'dart:async';
import 'dart:convert';

import '../model/external_info_settings.dart';
import 'earthquake.dart';
import 'earthquake_warning.dart';

String compactEarthquakeFeedWhitespace(Object? value, [int maxLength = 220]) {
  if (value is! String || value.isEmpty) return '';
  final compact = value.replaceAll(RegExp(r'\s+'), ' ').trim();
  return compact.length <= maxLength
      ? compact
      : '${compact.substring(0, maxLength)}…';
}

String _stableJson(Object? value) => jsonEncode(value);

String formatEarthquakeFeedJstDateTimeMinutes(String value) {
  final date = parseJstDateTime(value);
  if (date.millisecondsSinceEpoch == 0) return value;
  final clock = toJstClock(date);
  String two(int part) => part.toString().padLeft(2, '0');
  return '${clock.year}/${two(clock.month)}/${two(clock.day)} '
      '${two(clock.hour)}:${two(clock.minute)}';
}

class TrackedSnapshotEntry<TState> {
  const new({
    required this.signature,
    required this.notified,
    required this.updatedAt,
    required this.lastNotifiedAt,
    required this.state,
  });

  final String signature;
  final bool notified;
  final int updatedAt;
  final int? lastNotifiedAt;
  final TState state;

  TrackedSnapshotEntry<TState> copyWith({
    String? signature,
    bool? notified,
    int? updatedAt,
    int? lastNotifiedAt,
    TState? state,
  }) {
    return TrackedSnapshotEntry(
      signature: signature ?? this.signature,
      notified: notified ?? this.notified,
      updatedAt: updatedAt ?? this.updatedAt,
      lastNotifiedAt: lastNotifiedAt ?? this.lastNotifiedAt,
      state: state ?? this.state,
    );
  }
}

class SnapshotTransition<TState> {
  const new({
    required this.key,
    required this.changed,
    required this.prior,
    required this.current,
  });

  final String key;
  final bool changed;
  final TrackedSnapshotEntry<TState>? prior;
  final TrackedSnapshotEntry<TState> current;
}

class SnapshotDiffTracker<TState> {
  new({required this.maxEntries, this.ttlMs});

  final int maxEntries;
  final int? ttlMs;
  final _entries = <String, TrackedSnapshotEntry<TState>>{};

  SnapshotTransition<TState> record({
    required String key,
    required String signature,
    required TState state,
    required int now,
  }) {
    final prior = _entries[key];
    if (prior?.signature == signature) {
      return SnapshotTransition(
        key: key,
        changed: false,
        prior: prior,
        current: prior!,
      );
    }
    final current = TrackedSnapshotEntry<TState>(
      signature: signature,
      notified: prior?.notified ?? false,
      updatedAt: now,
      lastNotifiedAt: prior?.lastNotifiedAt,
      state: state,
    );
    _entries[key] = current;
    return SnapshotTransition(
      key: key,
      changed: true,
      prior: prior,
      current: current,
    );
  }

  void remember(
    Iterable<({String key, String signature, TState state})> records,
    int now,
  ) {
    for (final record in records) {
      final prior = _entries[record.key];
      _entries[record.key] = TrackedSnapshotEntry(
        signature: record.signature,
        notified: prior?.notified ?? false,
        updatedAt: now,
        lastNotifiedAt: prior?.lastNotifiedAt,
        state: record.state,
      );
    }
  }

  TrackedSnapshotEntry<TState>? get(String key) => _entries[key];

  Map<String, TrackedSnapshotEntry<TState>> snapshot() => Map.of(_entries);

  TrackedSnapshotEntry<TState>? markNotified(String key, int now) {
    final entry = _entries[key];
    if (entry == null) return null;
    final next = entry.copyWith(notified: true, lastNotifiedAt: now);
    _entries[key] = next;
    return next;
  }

  TrackedSnapshotEntry<TState>? updateState(String key, TState state) {
    final entry = _entries[key];
    if (entry == null) return null;
    final next = entry.copyWith(state: state);
    _entries[key] = next;
    return next;
  }

  void prune(int now) {
    final ttl = ttlMs;
    if (ttl != null) {
      final expired = _entries.entries
          .where((entry) => now - entry.value.updatedAt > ttl)
          .map((entry) => entry.key)
          .toList();
      for (final key in expired) {
        _entries.remove(key);
      }
    }
    while (_entries.length > maxEntries) {
      final oldest = _entries.keys.firstOrNull;
      if (oldest == null) break;
      _entries.remove(oldest);
    }
  }

  void reset() => _entries.clear();
}

class BaselineCoordinator<TPayload> {
  bool _ready = false;
  Future<bool>? _loading;
  TPayload? _pending;
  int _generation = 0;

  void initialize(
    Future<bool> Function() load,
    void Function(TPayload payload) flushPending,
  ) {
    if (_ready || _loading != null) return;
    final generation = _generation;
    final loading = Future<bool>.sync(load)
        .then((ok) {
          if (generation == _generation && ok) _ready = true;
          return ok;
        })
        .catchError((_) => false);
    _loading = loading;
    unawaited(
      loading.whenComplete(() {
        if (generation != _generation) return;
        _loading = null;
        final pending = _pending;
        _pending = null;
        if (pending != null) flushPending(pending);
      }),
    );
  }

  bool deferIfLoading(TPayload payload) {
    if (_ready || _loading == null) return false;
    _pending = payload;
    return true;
  }

  void markReady() => _ready = true;

  bool isReady() => _ready;

  void reset() {
    _generation++;
    _ready = false;
    _loading = null;
    _pending = null;
  }
}

typedef EarthquakeAdditionalFeedConnectionLogger = void Function(
  String type,
  String message,
);
typedef EarthquakeAdditionalFeedDataLogger = void Function(Object? data);
typedef EarthquakeAdditionalFeedNotifier = void Function(String message);
typedef EarthquakeAdditionalFeedBaselineLoader = Future<Object?> Function();

const _tsunamiLevelRank = {
  'none': 0,
  'cleared': 0,
  'forecast': 1,
  'advisory': 2,
  'warning': 3,
  'major_warning': 4,
};

const _tsunamiLevelLabels = {
  'major_warning': '大津波警報',
  'warning': '津波警報',
  'advisory': '津波注意報',
  'forecast': '津波予報',
  'cleared': '解除',
  'none': '津波なし',
};

class WolfxTsunamiData {
  const new({
    required this.status,
    this.reason,
    this.trusted,
    this.validUntil,
    this.report,
    this.areas,
    this.comments,
    this.text,
  });

  final String status;
  final String? reason;
  final bool? trusted;
  final String? validUntil;
  final Map<Object?, Object?>? report;
  final List<Map<Object?, Object?>>? areas;
  final Map<Object?, Object?>? comments;
  final String? text;
}

bool validateWolfxTsunamiData(Object? input) {
  return normalizeWolfxTsunamiData(input) != null;
}

WolfxTsunamiData? normalizeWolfxTsunamiData(Object? input) {
  if (input is! Map) return null;
  final map = input.cast<Object?, Object?>();
  if (map['type'] != 'jma_tsunami') return null;
  final status = map['status'];
  if (status is! String || status.isEmpty) return null;
  final trusted = map['trusted'];
  if (trusted != null && trusted is! bool) return null;
  final validUntil = map['validUntil'];
  if (validUntil != null && validUntil is! String) return null;
  final areasValue = map['areas'];
  List<Map<Object?, Object?>>? areas;
  if (areasValue != null) {
    if (areasValue is! List) return null;
    areas = [];
    for (final areaValue in areasValue) {
      if (areaValue is! Map) return null;
      final area = areaValue.cast<Object?, Object?>();
      if (area['name'] is! String || area['level'] is! String) return null;
      areas.add(area);
    }
  }
  final text = map['text'];
  if (text != null && text is! String) return null;
  final commentsValue = map['comments'];
  Map<Object?, Object?>? comments;
  if (commentsValue != null) {
    if (commentsValue is! Map) return null;
    comments = commentsValue.cast<Object?, Object?>();
    for (final key in ['forecast', 'warning', 'note', 'text']) {
      final comment = comments[key];
      if (comment != null && comment is! String) return null;
    }
  }
  final reportValue = map['report'];
  return WolfxTsunamiData(
    status: status,
    reason: map['reason'] as String?,
    trusted: trusted as bool?,
    validUntil: validUntil as String?,
    report: reportValue is Map ? reportValue.cast<Object?, Object?>() : null,
    areas: areas,
    comments: comments,
    text: text as String?,
  );
}

String? _stringValue(Object? value) => value is String ? value : null;

bool _isAllTsunamiAreasCleared(List<Map<Object?, Object?>>? areas) {
  return (areas?.isNotEmpty ?? false) &&
      areas!.every((area) => area['level'] == 'cleared');
}

bool isWolfxTsunamiCleared(WolfxTsunamiData data) {
  return data.status == 'cleared' || _isAllTsunamiAreasCleared(data.areas);
}

bool isWolfxTsunamiCancellation(WolfxTsunamiData data) {
  return data.report?['status'] == 'cancelled';
}

String highestWolfxTsunamiLevel(List<Map<Object?, Object?>>? areas) {
  var highest = 'none';
  for (final area in areas ?? const <Map<Object?, Object?>>[]) {
    final level = area['level'];
    if (level is String &&
        (_tsunamiLevelRank[level] ?? -1) > (_tsunamiLevelRank[highest] ?? -1)) {
      highest = level;
    }
  }
  return highest;
}

bool _isTrustedTsunamiSnapshot(WolfxTsunamiData data, int now) {
  final validUntil = data.validUntil;
  if (data.trusted != true || validUntil == null) return false;
  final parsed = parseJstDateTime(validUntil);
  return parsed.millisecondsSinceEpoch != 0 &&
      parsed.millisecondsSinceEpoch > now;
}

String _tsunamiSignature(WolfxTsunamiData data) {
  if (isWolfxTsunamiCancellation(data)) return 'cancelled';
  if (isWolfxTsunamiCleared(data)) return 'cleared';
  final report = data.report == null ? null : Map.of(data.report!);
  report?.remove('validUntil');
  return _stableJson([
    data.status,
    report,
    data.areas ?? const [],
    data.comments ?? const {},
    data.text ?? '',
  ]);
}

String _formatTsunamiArea(Map<Object?, Object?> area) {
  final maxWave = area['maxWave'] is Map
      ? (area['maxWave']! as Map).cast<Object?, Object?>()
      : null;
  final firstWave = area['firstWave'] is Map
      ? (area['firstWave']! as Map).cast<Object?, Object?>()
      : null;
  final wave =
      _stringValue(maxWave?['text']) ??
      _stringValue(firstWave?['text']) ??
      _stringValue(maxWave?['condition']) ??
      _stringValue(firstWave?['condition']);
  final name = area['name']! as String;
  return wave != null && wave.isNotEmpty ? '$name（$wave）' : name;
}

String _formatTsunamiJstTime(String value) {
  final date = parseJstDateTime(value);
  if (date.millisecondsSinceEpoch == 0) return '不明';
  final clock = toJstClock(date);
  String two(int part) => part.toString().padLeft(2, '0');
  return '${two(clock.hour)}:${two(clock.minute)}:${two(clock.second)}';
}

String formatTsunamiMessage(WolfxTsunamiData data) {
  if (isWolfxTsunamiCancellation(data)) {
    return '【津波情報 取消】\n先ほどの津波情報は取り消されました。最新の公式情報を確認してください。';
  }
  if (isWolfxTsunamiCleared(data)) {
    return '【津波情報】\n津波警報・注意報は解除されました。';
  }

  final level = highestWolfxTsunamiLevel(data.areas);
  final reportTitle = _stringValue(data.report?['title']);
  final lines = ['【${_tsunamiLevelLabels[level] ?? reportTitle ?? '津波情報'}】'];
  final issuedAt =
      _stringValue(data.report?['issuedAt']) ??
      _stringValue(data.report?['time']);
  if (issuedAt != null && issuedAt.isNotEmpty) {
    lines.add('発表時刻: ${_formatTsunamiJstTime(issuedAt)}');
  }

  final groups = <String, List<Map<Object?, Object?>>>{};
  for (final area in data.areas ?? const <Map<Object?, Object?>>[]) {
    final areaLevel = area['level'];
    if (areaLevel is! String || areaLevel == 'cleared' || areaLevel == 'none') {
      continue;
    }
    groups.putIfAbsent(areaLevel, () => []).add(area);
  }
  final sortedGroups = groups.entries.toList()
    ..sort(
      (a, b) => (_tsunamiLevelRank[b.key] ?? -1).compareTo(
        _tsunamiLevelRank[a.key] ?? -1,
      ),
    );
  for (final group in sortedGroups.take(4)) {
    final areas = group.value;
    final names = areas.take(3).map(_formatTsunamiArea).join('、');
    final suffix = areas.length > 3 ? ' ほか${areas.length - 3}地域' : '';
    lines.add('${_tsunamiLevelLabels[group.key] ?? group.key}: $names$suffix');
  }

  final comment = compactEarthquakeFeedWhitespace(
    _stringValue(data.comments?['warning']) ??
        _stringValue(data.comments?['forecast']) ??
        data.text,
  );
  if (comment.isNotEmpty) lines.add(comment);
  return lines.join('\n');
}

class WolfxTsunamiEventTracker {
  static const maxTrackedEvents = 20;
  static const eventTtlMs = 24 * 60 * 60 * 1000;

  final _events = SnapshotDiffTracker<List<String>>(
    maxEntries: maxTrackedEvents,
    ttlMs: eventTtlMs,
  );

  void process(
    Object? input,
    ExternalInfoSettings settings, {
    int? now,
    EarthquakeAdditionalFeedConnectionLogger? onConnectionLog,
    EarthquakeAdditionalFeedDataLogger? onDataLog,
    EarthquakeAdditionalFeedNotifier? onNotification,
  }) {
    final timestamp = now ?? DateTime.now().millisecondsSinceEpoch;
    final data = normalizeWolfxTsunamiData(input);
    if (data == null) {
      if (input is Map && input['type'] == 'jma_tsunami') {
        onConnectionLog?.call('error', '[jma_tsunami] Invalid tsunami payload');
      }
      return;
    }

    _events.prune(timestamp);
    final key = _resolveEventKey(data);
    final signature = _tsunamiSignature(data);
    var prior = _events.get(key);
    final reportId = data.report?['id'];
    if (prior != null &&
        reportId is String &&
        reportId.isNotEmpty &&
        !prior.state.contains(reportId) &&
        _isUsable(data, prior, timestamp)) {
      prior = _events.updateState(key, [...prior.state, reportId]) ?? prior;
    }

    if (prior?.signature == signature) return;
    if (!_isUsable(data, prior, timestamp)) {
      onConnectionLog?.call(
        'warning',
        '[jma_tsunami] Ignoring untrusted or expired tsunami state: ${data.status}',
      );
      return;
    }

    _events.record(
      key: key,
      signature: signature,
      state: {
        ...?prior?.state,
        if (reportId is String && reportId.isNotEmpty) reportId,
      }.toList(),
      now: timestamp,
    );
    if (!_shouldNotify(data, prior, settings)) return;

    onNotification?.call(formatTsunamiMessage(data));
    _events.markNotified(key, timestamp);
    if (settings.earthquakeWarningLogLevel == 'detailed') {
      onDataLog?.call({
        'source': 'jma_tsunami',
        'key': key,
        'status': data.status,
        'level': highestWolfxTsunamiLevel(data.areas),
      });
    }
  }

  bool _isUsable(
    WolfxTsunamiData data,
    TrackedSnapshotEntry<List<String>>? prior,
    int now,
  ) {
    return _isTrustedTsunamiSnapshot(data, now) ||
        (isWolfxTsunamiCancellation(data) && (prior?.notified ?? false));
  }

  bool _shouldNotify(
    WolfxTsunamiData data,
    TrackedSnapshotEntry<List<String>>? prior,
    ExternalInfoSettings settings,
  ) {
    final level = highestWolfxTsunamiLevel(data.areas);
    final hasWarning = ['major_warning', 'warning', 'advisory'].contains(level);
    final hasForecast = level == 'forecast';
    if (hasWarning && data.status == 'active') return true;
    if (hasForecast &&
        data.status == 'forecast_only' &&
        settings.enableTsunamiForecastNotification) {
      return true;
    }
    return (isWolfxTsunamiCancellation(data) || isWolfxTsunamiCleared(data)) &&
        (prior?.notified ?? false);
  }

  String _resolveEventKey(WolfxTsunamiData data) {
    final eventIds = data.report?['eventIds'];
    if (eventIds is List &&
        eventIds.isNotEmpty &&
        eventIds.first != null &&
        eventIds.first.toString().isNotEmpty) {
      return eventIds.first.toString();
    }
    final reportId = data.report?['id'];
    if (reportId != null && reportId.toString().isNotEmpty) {
      final id = reportId.toString();
      for (final entry in _events.snapshot().entries) {
        if (entry.value.state.contains(id)) return entry.key;
      }
      return 'report:$id';
    }
    final notified =
        _events
            .snapshot()
            .entries
            .where((entry) => entry.value.notified)
            .toList()
          ..sort((a, b) => b.value.updatedAt.compareTo(a.value.updatedAt));
    return notified.isEmpty ? 'current' : notified.first.key;
  }

  void reset() => _events.reset();
}

String _earthquakeInfoSignature(EarthquakeListEntry entry) {
  return _stableJson([
    entry.title,
    entry.timeFull,
    entry.location,
    entry.magnitude,
    entry.shindo,
    entry.maxLpgm ?? '',
    entry.depth,
    entry.latitude,
    entry.longitude,
    entry.info,
  ]);
}

String formatEarthquakeInfoMessage(EarthquakeListEntry entry) {
  final lines = [
    '【地震情報】',
    '発生時刻: ${formatEarthquakeFeedJstDateTimeMinutes(entry.timeFull.isNotEmpty ? entry.timeFull : entry.time)}',
    '震源地: ${entry.location.isEmpty ? '不明' : entry.location}',
  ];
  final details = [
    if (entry.magnitude.isNotEmpty && entry.magnitude != '0.0')
      'M${entry.magnitude}',
    if (entry.depth.isNotEmpty && entry.depth != '0km') '深さ${entry.depth}',
  ].join(' ');
  if (details.isNotEmpty) lines.add(details);
  lines.add('最大震度: ${formatEarthquakeIntensity(entry.shindo)}');
  if (entry.maxLpgm != null && entry.maxLpgm!.isNotEmpty) {
    lines.add('最大長周期地震動階級: ${entry.maxLpgm}');
  }
  final info = compactEarthquakeFeedWhitespace(entry.info, 180);
  if (info.isNotEmpty) lines.add(info);
  return lines.join('\n');
}

class EarthquakeInfoProcessor {
  new({
    required this.baselineLoader,
    this.settingsGetter,
    this.onNotification,
    this.onConnectionLog,
    this.onDataLog,
  });

  final EarthquakeAdditionalFeedBaselineLoader baselineLoader;
  final ExternalInfoSettings Function()? settingsGetter;
  final EarthquakeAdditionalFeedNotifier? onNotification;
  final EarthquakeAdditionalFeedConnectionLogger? onConnectionLog;
  final EarthquakeAdditionalFeedDataLogger? onDataLog;

  final _events = SnapshotDiffTracker<Map<String, Object?>>(maxEntries: 100);
  late final BaselineCoordinator<({Object? payload, int now})> _baseline =
      BaselineCoordinator();

  void initializeBaseline() {
    _baseline.initialize(
      () async {
        try {
          final entries = extractEarthquakeListEntries(await baselineLoader());
          _remember(entries, DateTime.now().millisecondsSinceEpoch);
          onConnectionLog?.call(
            'info',
            '[jma_eqlist] Initialized baseline with ${entries.length} entries',
          );
          return true;
        } catch (error) {
          onConnectionLog?.call(
            'error',
            '[jma_eqlist] Failed to initialize baseline: $error',
          );
          return false;
        }
      },
      (pending) => process(
        pending.payload,
        settingsGetter?.call() ?? _lastSettings,
        now: pending.now,
      ),
    );
  }

  ExternalInfoSettings _lastSettings = const ExternalInfoSettings();

  void process(Object? input, ExternalInfoSettings settings, {int? now}) {
    _lastSettings = settings;
    if (input is! Map || input['type'] != 'jma_eqlist') return;
    final timestamp = now ?? DateTime.now().millisecondsSinceEpoch;
    if (_baseline.deferIfLoading((payload: input, now: timestamp))) return;

    final entries = extractEarthquakeListEntries(input);
    if (entries.isEmpty) {
      onConnectionLog?.call(
        'error',
        '[jma_eqlist] Invalid earthquake list payload',
      );
      return;
    }

    _events.prune(timestamp);
    if (!_baseline.isReady()) {
      _remember(entries, timestamp);
      _baseline.markReady();
      onConnectionLog?.call(
        'info',
        '[jma_eqlist] Initialized baseline with ${entries.length} entries',
      );
      return;
    }

    for (final entry in entries) {
      final transition = _events.record(
        key: entry.eventId,
        signature: _earthquakeInfoSignature(entry),
        state: const {},
        now: timestamp,
      );
      if (!transition.changed ||
          !earthquakeWarningIntensityExceedsThreshold(
            entry.shindo,
            settings.earthquakeWarningIntensity,
          )) {
        continue;
      }
      onNotification?.call(formatEarthquakeInfoMessage(entry));
      _events.markNotified(entry.eventId, timestamp);
      if (settings.earthquakeWarningLogLevel == 'detailed') {
        onDataLog?.call({
          'source': 'jma_eqlist',
          'eventId': entry.eventId,
          'updated': transition.prior != null,
        });
      }
    }
  }

  void _remember(List<EarthquakeListEntry> entries, int now) {
    _events.remember(
      entries.map(
        (entry) => (
          key: entry.eventId,
          signature: _earthquakeInfoSignature(entry),
          state: const <String, Object?>{},
        ),
      ),
      now,
    );
  }

  void reset() {
    _events.reset();
    _baseline.reset();
  }
}

const _importantSpecialEqProducts = {'VYSE50', 'VYSE51', 'VYSE60'};

const _specialEqProductLabels = {
  'VYSE50': '南海トラフ地震臨時情報',
  'VYSE51': '南海トラフ地震臨時情報（解説）',
  'VYSE52': '南海トラフ地震関連解説情報',
  'VYSE60': '北海道・三陸沖後発地震注意情報',
};

bool validateWolfxSpecialEqData(Object? input) {
  if (input is! Map) return false;
  final map = input.cast<Object?, Object?>();
  if (map['type'] != 'jma_special_eq') return false;
  final reports = map['reports'];
  if (reports != null &&
      (reports is! List || reports.any((report) => report is! Map))) {
    return false;
  }
  final appendices = map['appendices'];
  return appendices == null || appendices is List;
}

String _specialEqSignature(Map<Object?, Object?> report, String appendix) {
  return _stableJson([
    report['product'] ?? '',
    report['time'] ?? '',
    report['status'] ?? '',
    report['eventIds'] ?? const [],
    report['kind'] ?? '',
    report['code'] ?? '',
    report['label'] ?? '',
    report['title'] ?? '',
    report['text'] ?? '',
    report['notice'] ?? '',
    report['next'] ?? '',
    report['appendix'] ?? '',
    appendix,
  ]);
}

String _specialEqKey(Map<Object?, Object?> report, String appendix) {
  final id = report['id'];
  return id != null ? id.toString() : _specialEqSignature(report, appendix);
}

String _specialEqTitle(Map<Object?, Object?> report) {
  final product = report['product']?.toString() ?? '';
  final label =
      _specialEqProductLabels[product] ??
      _stringValue(report['label']) ??
      _stringValue(report['title']) ??
      '特別地震情報';
  final kind = _stringValue(report['kind']);
  return kind != null && kind.isNotEmpty ? '$label（$kind）' : label;
}

String formatSpecialEqMessage(Map<Object?, Object?> report) {
  final title = _specialEqTitle(report);
  final status = _stringValue(report['status']);
  final heading = status != null && status.isNotEmpty
      ? '$title・$status'
      : title;
  final lines = ['【$heading】'];
  final time = _stringValue(report['time']);
  if (time != null && time.isNotEmpty) {
    lines.add('発表時刻: ${formatEarthquakeFeedJstDateTimeMinutes(time)}');
  }
  final body = compactEarthquakeFeedWhitespace(
    _stringValue(report['text']) ?? _stringValue(report['title']),
  );
  if (body.isNotEmpty) lines.add(body);
  final notice = compactEarthquakeFeedWhitespace(
    _stringValue(report['notice']),
    160,
  );
  if (notice.isNotEmpty) lines.add(notice);
  return lines.join('\n');
}

class SpecialEqProcessor {
  new({
    required this.baselineLoader,
    this.settingsGetter,
    this.onNotification,
    this.onConnectionLog,
    this.onDataLog,
  });

  final EarthquakeAdditionalFeedBaselineLoader baselineLoader;
  final ExternalInfoSettings Function()? settingsGetter;
  final EarthquakeAdditionalFeedNotifier? onNotification;
  final EarthquakeAdditionalFeedConnectionLogger? onConnectionLog;
  final EarthquakeAdditionalFeedDataLogger? onDataLog;

  final _trackedReports = SnapshotDiffTracker<Map<String, Object?>>(
    maxEntries: 1 << 30,
  );
  final _baseline = BaselineCoordinator<({Object? payload, int now})>();

  void initializeBaseline() {
    _baseline.initialize(
      () async {
        try {
          final payload = await baselineLoader();
          final typedPayload = payload is Map
              ? <Object?, Object?>{
                  ...payload.cast<Object?, Object?>(),
                  'type': 'jma_special_eq',
                }
              : payload;
          if (!validateWolfxSpecialEqData(typedPayload)) {
            throw StateError('Invalid special earthquake baseline');
          }
          final map = typedPayload! as Map;
          _remember(
            map.cast<Object?, Object?>(),
            DateTime.now().millisecondsSinceEpoch,
          );
          final reports = map['reports'];
          onConnectionLog?.call(
            'info',
            '[jma_special_eq] Initialized baseline with ${reports is List ? reports.length : 0} reports',
          );
          return true;
        } catch (error) {
          onConnectionLog?.call(
            'error',
            '[jma_special_eq] Failed to initialize baseline: $error',
          );
          return false;
        }
      },
      (pending) => process(
        pending.payload,
        settingsGetter?.call() ?? _lastSettings,
        now: pending.now,
      ),
    );
  }

  ExternalInfoSettings _lastSettings = const ExternalInfoSettings();

  void process(Object? input, ExternalInfoSettings settings, {int? now}) {
    _lastSettings = settings;
    final timestamp = now ?? DateTime.now().millisecondsSinceEpoch;
    if (!validateWolfxSpecialEqData(input)) {
      onConnectionLog?.call(
        'error',
        '[jma_special_eq] Invalid special earthquake payload',
      );
      return;
    }
    if (_baseline.deferIfLoading((payload: input, now: timestamp))) return;
    final map = (input! as Map).cast<Object?, Object?>();

    if (!_baseline.isReady()) {
      _remember(map, timestamp);
      _baseline.markReady();
      final reports = map['reports'];
      onConnectionLog?.call(
        'info',
        '[jma_special_eq] Initialized baseline with ${reports is List ? reports.length : 0} reports',
      );
      return;
    }

    final appendices = map['appendices'] is List
        ? map['appendices']! as List
        : const <Object?>[];
    final reports = map['reports'] is List
        ? map['reports']! as List
        : const <Object?>[];
    for (final reportValue in reports) {
      final report = (reportValue! as Map).cast<Object?, Object?>();
      final appendixIndex = report['appendix'];
      final appendix =
          appendixIndex is int &&
              appendixIndex >= 0 &&
              appendixIndex < appendices.length
          ? appendices[appendixIndex]?.toString() ?? ''
          : '';
      final key = _specialEqKey(report, appendix);
      final transition = _trackedReports.record(
        key: key,
        signature: _specialEqSignature(report, appendix),
        state: const {},
        now: timestamp,
      );
      if (!transition.changed ||
          !_importantSpecialEqProducts.contains(
            report['product']?.toString() ?? '',
          )) {
        continue;
      }
      onNotification?.call(formatSpecialEqMessage(report));
      _trackedReports.markNotified(key, timestamp);
      if (settings.earthquakeWarningLogLevel == 'detailed') {
        onDataLog?.call({
          'source': 'jma_special_eq',
          'product': report['product'] ?? '',
          'id': key,
        });
      }
    }
  }

  void _remember(Map<Object?, Object?> data, int now) {
    final appendices = data['appendices'] is List
        ? data['appendices']! as List
        : const <Object?>[];
    final reports = data['reports'] is List
        ? data['reports']! as List
        : const <Object?>[];
    _trackedReports.remember(
      reports.map((reportValue) {
        final report = (reportValue! as Map).cast<Object?, Object?>();
        final appendixIndex = report['appendix'];
        final appendix =
            appendixIndex is int &&
                appendixIndex >= 0 &&
                appendixIndex < appendices.length
            ? appendices[appendixIndex]?.toString() ?? ''
            : '';
        return (
          key: _specialEqKey(report, appendix),
          signature: _specialEqSignature(report, appendix),
          state: const <String, Object?>{},
        );
      }),
      now,
    );
  }

  void reset() {
    _trackedReports.reset();
    _baseline.reset();
  }
}
