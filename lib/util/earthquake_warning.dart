import '../i18n/strings.g.dart';
import '../model/external_info_settings.dart';
import 'earthquake.dart';

const wolfxAggregateWebSocketUrl =
    'wss://ws-api.wolfx.jp/all_eew?exclude=sc_eew,fj_eew,cq_eew,cenc_eew,cenc_eqlist,cwa_eew';
const earthquakeWarningIntensityOrder = [
  '1',
  '2',
  '3',
  '4',
  '5-',
  '5+',
  '6-',
  '6+',
  '7',
];

class const EarthquakeWarningIssue({
  required final String source,
  required final String status,
});

class const EarthquakeWarningAccuracy({
  required final String epicenter,
  required final String depth,
  required final String magnitude,
});

class const EarthquakeWarningMaxIntChange({
  required final String string,
  required final String reason,
});

class const EarthquakeWarningArea({
  required final String chiiki,
  required final String shindo1,
  required final String shindo2,
  required final String time,
  required final String type,
  required final String arrive,
});

class const EarthquakeWarningData({
  required final String title,
  required final String codeType,
  required final EarthquakeWarningIssue issue,
  required final String eventId,
  required final int serial,
  required final String announcedTime,
  required final String originTime,
  required final String hypocenter,
  required final double latitude,
  required final double longitude,
  required final double depth,
  required final String maxIntensity,
  required final EarthquakeWarningAccuracy accuracy,
  required final EarthquakeWarningMaxIntChange maxIntChange,
  required final List<EarthquakeWarningArea> warnAreas,
  required final bool isSea,
  required final bool isTraining,
  required final bool isAssumption,
  required final bool isWarn,
  required final bool isFinal,
  required final bool isCancel,
  required final String originalText,
  final double? magnitude,
});

enum EarthquakeWarningDecisionReason {
  notify,
  training,
  duplicateReport,
  cancelledEvent,
  finishedEvent,
  unnotifiedCancellation,
  belowIntensityThreshold,
  outsideRegion,
  reportFiltered,
  throttled,
}

class const EarthquakeWarningDecision({
  required final bool notify,
  required final EarthquakeWarningDecisionReason reason,
});

String _string(Object? value) => value is String ? value : '';

double? _number(Object? value) {
  if (value is num && value.isFinite) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? _integer(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite && value.roundToDouble() == value) {
    return value.toInt();
  }
  if (value is String) return int.tryParse(value);
  return null;
}

EarthquakeWarningArea? _normalizeWarnArea(Object? input) {
  if (input is! Map) return null;
  final map = input.cast<Object?, Object?>();
  final chiiki = map['Chiiki'];
  if (chiiki is! String) return null;
  final arrive = map['Arrive'];
  return EarthquakeWarningArea(
    chiiki: chiiki,
    shindo1: _string(map['Shindo1']),
    shindo2: _string(map['Shindo2']),
    time: _string(map['Time']),
    type: _string(map['Type']),
    arrive: arrive is String
        ? arrive
        : arrive == true
        ? '到達済'
        : '',
  );
}

EarthquakeWarningData? normalizeWolfxEarthquakeWarning(
  Object? input, {
  void Function(String message)? log,
}) {
  if (input is! Map) {
    log?.call('地震データがオブジェクトではありません');
    return null;
  }
  final map = input.cast<Object?, Object?>();
  if (map['type'] != 'jma_eew') return null;

  String? invalidReason;
  final eventId = map['EventID'];
  final announcedTime = map['AnnouncedTime'];
  final hypocenter = map['Hypocenter'];
  final maxIntensity = map['MaxIntensity'];
  if (eventId is! String || eventId.isEmpty) {
    invalidReason = '地震データに有効な EventID がありません';
  } else if (announcedTime is! String || announcedTime.isEmpty) {
    invalidReason = '地震データに有効な AnnouncedTime がありません';
  } else if (hypocenter is! String) {
    invalidReason = '地震データの Hypocenter が文字列ではありません';
  } else if (maxIntensity is! String || maxIntensity.isEmpty) {
    invalidReason = '地震データに有効な MaxIntensity がありません';
  }
  final serial = _integer(map['Serial']);
  final latitude = _number(map['Latitude']);
  final longitude = _number(map['Longitude']);
  final depth = _number(map['Depth']);
  if (invalidReason == null &&
      (serial == null ||
          latitude == null ||
          longitude == null ||
          depth == null)) {
    invalidReason = '地震データの数値フィールドが無効です';
  }
  if (invalidReason != null ||
      eventId is! String ||
      announcedTime is! String ||
      hypocenter is! String ||
      maxIntensity is! String ||
      serial == null ||
      latitude == null ||
      longitude == null ||
      depth == null) {
    if (invalidReason != null) log?.call(invalidReason);
    return null;
  }

  final issue = map['Issue'] is Map
      ? (map['Issue']! as Map).cast<Object?, Object?>()
      : const <Object?, Object?>{};
  final accuracy = map['Accuracy'] is Map
      ? (map['Accuracy']! as Map).cast<Object?, Object?>()
      : const <Object?, Object?>{};
  final maxIntChange = map['MaxIntChange'] is Map
      ? (map['MaxIntChange']! as Map).cast<Object?, Object?>()
      : const <Object?, Object?>{};
  final magnitude =
      _number(map['Magnitude']) ??
      _number(map['Magunitude']) ??
      _number(map['magnitude']);
  final originTime = map['OriginTime'];
  final warnAreas = map['WarnArea'];

  return EarthquakeWarningData(
    title: _string(map['Title']),
    codeType: _string(map['CodeType']),
    issue: EarthquakeWarningIssue(
      source: _string(issue['Source']),
      status: _string(issue['Status']),
    ),
    eventId: eventId,
    serial: serial,
    announcedTime: announcedTime,
    originTime: originTime is String && originTime.isNotEmpty
        ? originTime
        : announcedTime,
    hypocenter: hypocenter,
    latitude: latitude,
    longitude: longitude,
    magnitude: magnitude,
    depth: depth,
    maxIntensity: maxIntensity,
    accuracy: EarthquakeWarningAccuracy(
      epicenter: _string(accuracy['Epicenter']),
      depth: _string(accuracy['Depth']),
      magnitude: _string(accuracy['Magnitude']),
    ),
    maxIntChange: EarthquakeWarningMaxIntChange(
      string: _string(maxIntChange['String']),
      reason: _string(maxIntChange['Reason']),
    ),
    warnAreas: warnAreas is List
        ? warnAreas
              .map(_normalizeWarnArea)
              .whereType<EarthquakeWarningArea>()
              .toList()
        : const [],
    isSea: map['isSea'] == true,
    isTraining: map['isTraining'] == true,
    isAssumption: map['isAssumption'] == true,
    isWarn: map['isWarn'] == true,
    isFinal: map['isFinal'] == true,
    isCancel: map['isCancel'] == true,
    originalText: _string(map['OriginalText']),
  );
}

int earthquakeWarningIntensityIndex(String intensity) {
  return earthquakeWarningIntensityOrder.indexOf(
    normalizeEarthquakeIntensity(intensity),
  );
}

bool earthquakeWarningIntensityExceedsThreshold(
  String intensity,
  String threshold,
) {
  if (intensity.isEmpty) return false;
  return earthquakeWarningIntensityIndex(intensity) >=
      earthquakeWarningIntensityIndex(threshold);
}

const _regionAreaKeywords = <String, List<String>>{
  'hokkaido': [
    '北海道',
    '石狩',
    '後志',
    '空知',
    '上川',
    '留萌',
    '宗谷',
    'オホーツク',
    '網走',
    '北見',
    '十勝',
    '釧路',
    '根室',
    '胆振',
    '日高',
    '渡島',
    '檜山',
    '札幌',
    '函館',
    '旭川',
    '室蘭',
    '苫小牧',
    '帯広',
    '稚内',
  ],
  'tohoku': ['青森', '岩手', '宮城', '秋田', '山形', '福島', '津軽', '陸前', '陸中', '磐城', '会津'],
  'kanto': [
    '茨城',
    '栃木',
    '群馬',
    '埼玉',
    '千葉',
    '東京',
    '神奈川',
    '伊豆諸島',
    '伊豆大島',
    '新島',
    '三宅島',
    '八丈島',
    '小笠原',
  ],
  'chubu': [
    '新潟',
    '富山',
    '石川',
    '福井',
    '山梨',
    '長野',
    '岐阜',
    '静岡',
    '愛知',
    '佐渡',
    '能登',
    '飛騨',
    '美濃',
    '駿河',
    '遠江',
    '伊豆半島',
  ],
  'kinki': ['三重', '滋賀', '京都府', '大阪', '兵庫', '奈良', '和歌山', '伊勢', '紀伊'],
  'chugoku': [
    '鳥取',
    '島根',
    '岡山',
    '広島',
    '山口',
    '出雲',
    '石見',
    '備前',
    '備中',
    '備後',
    '安芸',
    '周防',
    '長門',
  ],
  'shikoku': ['徳島', '香川', '愛媛', '高知', '阿波', '讃岐', '伊予', '土佐'],
  'kyushu': [
    '福岡',
    '佐賀',
    '長崎',
    '熊本',
    '大分',
    '宮崎',
    '鹿児島',
    '沖縄',
    '奄美',
    '壱岐',
    '対馬',
    '種子島',
    '屋久島',
  ],
};

String earthquakeWarningRegionFromCoordinates(
  double latitude,
  double longitude,
) {
  if (latitude >= 41.5) return 'hokkaido';
  if (latitude >= 38.0) return 'tohoku';
  if (latitude >= 35.0 && longitude >= 138.5) return 'kanto';
  if (latitude >= 35.0) return 'chubu';
  if (latitude >= 33.5 && longitude >= 135.0) return 'kinki';
  if (latitude >= 33.5) return 'chugoku';
  if (latitude >= 32.0) return 'shikoku';
  return 'kyushu';
}

bool passesEarthquakeWarningRegionFilter(
  EarthquakeWarningData data,
  ExternalInfoSettings settings,
) {
  if (!settings.enableEarthquakeWarningRegionFilter) return true;
  final selectedRegions = settings.earthquakeWarningRegionFilter;
  if (selectedRegions.isEmpty) return true;

  final warnedRegions = <String>{};
  for (final area in data.warnAreas) {
    for (final entry in _regionAreaKeywords.entries) {
      if (entry.value.any((keyword) => area.chiiki.contains(keyword))) {
        warnedRegions.add(entry.key);
      }
    }
  }
  if (warnedRegions.isNotEmpty) {
    return selectedRegions.any(warnedRegions.contains);
  }
  return selectedRegions.contains(
    earthquakeWarningRegionFromCoordinates(data.latitude, data.longitude),
  );
}

bool passesEarthquakeWarningReportFilter(
  EarthquakeWarningData data,
  ExternalInfoSettings settings,
) {
  final filterMode = settings.earthquakeWarningReportFilterMode;
  if ((filterMode == 'final' || filterMode == 'both') &&
      settings.earthquakeWarningFinalOnly &&
      !data.isFinal) {
    return false;
  }
  final nth = settings.earthquakeWarningReportNumber;
  return switch (filterMode) {
    'nth' => nth != null && data.serial == nth,
    'final' => data.isFinal,
    'both' => (nth != null && data.serial == nth) || data.isFinal,
    _ => true,
  };
}

class _TrackedWarningEvent {
  int lastSerial = 0;
  bool isFinal = false;
  bool isCancel = false;
  bool notified = false;
  int updatedAt = 0;
}

class EarthquakeWarningDecider {
  static const maxTrackedEvents = 100;
  static const eventTtlMs = 24 * 60 * 60 * 1000;

  final _events = <String, _TrackedWarningEvent>{};
  final _recentAlerts = <String, int>{};

  void _pruneEvents(int now) {
    final expired = _events.entries
        .where((entry) => now - entry.value.updatedAt > eventTtlMs)
        .map((entry) => entry.key)
        .toList();
    for (final key in expired) {
      _events.remove(key);
    }
    while (_events.length > maxTrackedEvents) {
      final oldest = _events.entries.reduce(
        (a, b) => a.value.updatedAt <= b.value.updatedAt ? a : b,
      );
      _events.remove(oldest.key);
    }
  }

  bool _isThrottled(String eventId, ExternalInfoSettings settings, int now) {
    if (eventId.isEmpty) return false;
    final throttleMs =
        (settings.earthquakeWarningThrottleTimeSec < 0
            ? 0
            : settings.earthquakeWarningThrottleTimeSec) *
        1000;
    if (throttleMs <= 0) return false;
    final lastNotifiedAt = _recentAlerts[eventId];
    if (lastNotifiedAt != null && now - lastNotifiedAt < throttleMs) {
      return true;
    }
    _recentAlerts[eventId] = now;
    final expired = _recentAlerts.entries
        .where((entry) => now - entry.value >= throttleMs)
        .map((entry) => entry.key)
        .toList();
    for (final key in expired) {
      if (key != eventId) _recentAlerts.remove(key);
    }
    while (_recentAlerts.length > maxTrackedEvents) {
      final oldest = _recentAlerts.entries.reduce(
        (a, b) => a.value <= b.value ? a : b,
      );
      _recentAlerts.remove(oldest.key);
    }
    return false;
  }

  EarthquakeWarningDecision consume(
    EarthquakeWarningData data,
    ExternalInfoSettings settings, {
    int? now,
  }) {
    final timestamp = now ?? DateTime.now().millisecondsSinceEpoch;
    if (data.isTraining && settings.earthquakeWarningIgnoreTraining) {
      return const EarthquakeWarningDecision(
        notify: false,
        reason: EarthquakeWarningDecisionReason.training,
      );
    }

    _pruneEvents(timestamp);
    final existing = _events[data.eventId];
    if (existing != null) {
      if (data.serial <= existing.lastSerial) {
        return const EarthquakeWarningDecision(
          notify: false,
          reason: EarthquakeWarningDecisionReason.duplicateReport,
        );
      }
      if (existing.isCancel) {
        return const EarthquakeWarningDecision(
          notify: false,
          reason: EarthquakeWarningDecisionReason.cancelledEvent,
        );
      }
      if (existing.isFinal && !data.isCancel) {
        return const EarthquakeWarningDecision(
          notify: false,
          reason: EarthquakeWarningDecisionReason.finishedEvent,
        );
      }
    }

    final tracked =
        existing ??
        (_TrackedWarningEvent()
          ..lastSerial = 0
          ..isFinal = false
          ..isCancel = false
          ..notified = false
          ..updatedAt = timestamp);
    final wasNotified = tracked.notified;
    tracked.lastSerial = data.serial;
    tracked.isFinal = data.isFinal;
    tracked.isCancel = data.isCancel;
    tracked.updatedAt = timestamp;
    _events[data.eventId] = tracked;

    if (data.isCancel) {
      return EarthquakeWarningDecision(
        notify: wasNotified,
        reason: wasNotified
            ? EarthquakeWarningDecisionReason.notify
            : EarthquakeWarningDecisionReason.unnotifiedCancellation,
      );
    }
    if (!earthquakeWarningIntensityExceedsThreshold(
      data.maxIntensity,
      settings.earthquakeWarningIntensity,
    )) {
      return const EarthquakeWarningDecision(
        notify: false,
        reason: EarthquakeWarningDecisionReason.belowIntensityThreshold,
      );
    }
    if (settings.enableEarthquakeWarningRegionFilter &&
        !passesEarthquakeWarningRegionFilter(data, settings)) {
      return const EarthquakeWarningDecision(
        notify: false,
        reason: EarthquakeWarningDecisionReason.outsideRegion,
      );
    }
    if (!passesEarthquakeWarningReportFilter(data, settings)) {
      return const EarthquakeWarningDecision(
        notify: false,
        reason: EarthquakeWarningDecisionReason.reportFiltered,
      );
    }
    if (_isThrottled(data.eventId, settings, timestamp)) {
      return const EarthquakeWarningDecision(
        notify: false,
        reason: EarthquakeWarningDecisionReason.throttled,
      );
    }

    tracked.notified = true;
    return const EarthquakeWarningDecision(
      notify: true,
      reason: EarthquakeWarningDecisionReason.notify,
    );
  }

  void reset() {
    _events.clear();
    _recentAlerts.clear();
  }
}

double? earthquakeWarningMagnitude(EarthquakeWarningData data) {
  final magnitude = data.magnitude;
  return magnitude != null && magnitude.isFinite ? magnitude : null;
}

String formatEarthquakeWarningMagnitude(EarthquakeWarningData data) {
  final magnitude = earthquakeWarningMagnitude(data);
  if (magnitude == null || magnitude == 0) return '';
  if (data.isAssumption && magnitude == 1) {
    return t.aria.earthquakeWarningAssumedMagnitude;
  }
  return 'M$magnitude';
}

String formatEarthquakeWarningDepth(EarthquakeWarningData data) {
  if (data.depth == 0) return '';
  if ((data.isAssumption || data.codeType.contains('最大予測震度のみ')) &&
      data.depth == 10) {
    return t.aria.earthquakeWarningAssumedDepth;
  }
  final depth = data.depth == data.depth.roundToDouble()
      ? data.depth.toInt().toString()
      : data.depth.toString();
  return t.aria.earthquakeWarningDepthValue(depth: depth);
}

String formatEarthquakeWarningJstTime(String value) {
  final date = parseJstDateTime(value);
  if (date.millisecondsSinceEpoch == 0) {
    return t.misskey.unknown;
  }
  final clock = toJstClock(date);
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(clock.hour)}:${two(clock.minute)}:${two(clock.second)}';
}

String _detailLine(EarthquakeWarningData data) {
  final details = [
    formatEarthquakeWarningDepth(data),
    formatEarthquakeWarningMagnitude(data),
  ].where((part) => part.isNotEmpty).join(' ');
  return details.isEmpty ? '' : '\n$details';
}

String formatEarthquakeWarningMessage(
  EarthquakeWarningData data,
  ExternalInfoSettings settings,
) {
  final intensity = formatEarthquakeIntensity(data.maxIntensity);
  final location = data.hypocenter.isEmpty
      ? t.aria.earthquakeWarningUnknownLocation
      : data.hypocenter;
  final style = settings.earthquakeWarningNotificationStyle;

  if (data.isCancel) {
    return style == 'simple'
        ? t.aria.earthquakeWarningCancelSimpleMessage
        : t.aria.earthquakeWarningCancelMessage;
  }
  if (style == 'simple') {
    return t.aria.earthquakeWarningSimpleMessage(
      location: location,
      intensity: intensity,
    );
  }
  if (style == 'detailed') {
    final flags =
        '${data.isTraining ? t.aria.earthquakeWarningTrainingFlag : ''}'
        '${data.isWarn ? t.aria.earthquakeWarningWarningFlag : t.aria.earthquakeWarningForecastFlag}'
        '${data.isFinal ? t.aria.earthquakeWarningFinalFlag : ''}';
    return t.aria.earthquakeWarningDetailedMessage(
      flags: flags,
      time: formatEarthquakeWarningJstTime(data.originTime),
      location: location,
      details: _detailLine(data),
      intensity: intensity,
    );
  }
  return t.aria.earthquakeWarningStandardMessage(
    location: location,
    details: _detailLine(data),
    intensity: intensity,
  );
}

EarthquakeWarningData createEarthquakeWarningTestAlert(
  ExternalInfoSettings settings,
) {
  final thresholdIndex = earthquakeWarningIntensityOrder.indexOf(
    settings.earthquakeWarningIntensity,
  );
  final intensity =
      earthquakeWarningIntensityOrder[(thresholdIndex + 1).clamp(
        0,
        earthquakeWarningIntensityOrder.length - 1,
      )];
  final now = DateTime.now().toUtc().toIso8601String();
  return EarthquakeWarningData(
    title: '緊急地震速報（テスト）',
    codeType: 'テスト',
    issue: const EarthquakeWarningIssue(source: '気象庁', status: 'テスト配信'),
    eventId: 'TEST12345',
    serial: 1,
    announcedTime: now,
    originTime: now,
    hypocenter: 'テスト震源地',
    latitude: 35.6895,
    longitude: 139.6917,
    magnitude: 6.5,
    depth: 10,
    maxIntensity: intensity,
    accuracy: const EarthquakeWarningAccuracy(
      epicenter: 'テスト',
      depth: 'テスト',
      magnitude: 'テスト',
    ),
    maxIntChange: const EarthquakeWarningMaxIntChange(string: '', reason: ''),
    warnAreas: [
      EarthquakeWarningArea(
        chiiki: 'テスト地域',
        shindo1: settings.earthquakeWarningIntensity,
        shindo2: '1',
        time: now,
        type: '予報',
        arrive: '',
      ),
    ],
    isSea: false,
    isTraining: true,
    isAssumption: false,
    isWarn: true,
    isFinal: false,
    isCancel: false,
    originalText: 'テスト配信用データ',
  );
}
