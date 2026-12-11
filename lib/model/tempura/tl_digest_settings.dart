// ignore_for_file: unnecessary_type_name_in_constructor

import 'dart:convert';

class const TempuraTlDigestSettings({
  final List<String> visibilities = const ['public', 'home'],
  final String cwMode = 'cwOnly',
  final bool includeRenotes = true,
  final String userFilterMode = 'off',
  final List<String> userFilterUserIds = const [],
  final String prompt = '',
  final String? followersConsentDestination,
  final int maxNotes = 100,
  final int absenceThresholdMinutes = 60,
  final bool autoGenerate = false,
}) {
  TempuraTlDigestSettings copyWith({
    List<String>? visibilities,
    String? cwMode,
    bool? includeRenotes,
    String? userFilterMode,
    List<String>? userFilterUserIds,
    String? prompt,
    Object? followersConsentDestination = _sentinel,
    int? maxNotes,
    int? absenceThresholdMinutes,
    bool? autoGenerate,
  }) {
    return TempuraTlDigestSettings(
      visibilities: visibilities ?? this.visibilities,
      cwMode: cwMode ?? this.cwMode,
      includeRenotes: includeRenotes ?? this.includeRenotes,
      userFilterMode: userFilterMode ?? this.userFilterMode,
      userFilterUserIds: userFilterUserIds ?? this.userFilterUserIds,
      prompt: prompt ?? this.prompt,
      followersConsentDestination:
          identical(followersConsentDestination, _sentinel)
          ? this.followersConsentDestination
          : followersConsentDestination as String?,
      maxNotes: maxNotes ?? this.maxNotes,
      absenceThresholdMinutes:
          absenceThresholdMinutes ?? this.absenceThresholdMinutes,
      autoGenerate: autoGenerate ?? this.autoGenerate,
    );
  }

  static const _sentinel = Object();

  Map<String, dynamic> toJson() => {
    'visibilities': visibilities,
    'cwMode': cwMode,
    'includeRenotes': includeRenotes,
    'userFilterMode': userFilterMode,
    'userFilterUserIds': userFilterUserIds,
    'prompt': prompt,
    if (followersConsentDestination != null)
      'followersConsentDestination': followersConsentDestination,
    'maxNotes': maxNotes,
    'absenceThresholdMinutes': absenceThresholdMinutes,
    'autoGenerate': autoGenerate,
  };

  factory TempuraTlDigestSettings.fromJson(Map<String, dynamic> json) {
    return TempuraTlDigestSettings(
      visibilities: switch (json['visibilities']) {
        final List<dynamic> values => values.whereType<String>().toList(),
        _ => const ['public', 'home'],
      },
      cwMode: json['cwMode'] as String? ?? 'cwOnly',
      includeRenotes: json['includeRenotes'] as bool? ?? true,
      userFilterMode: json['userFilterMode'] as String? ?? 'off',
      userFilterUserIds: switch (json['userFilterUserIds']) {
        final List<dynamic> values => values.whereType<String>().toList(),
        _ => const [],
      },
      prompt: json['prompt'] as String? ?? '',
      followersConsentDestination:
          json['followersConsentDestination'] as String?,
      maxNotes: (json['maxNotes'] as num?)?.toInt() ?? 100,
      absenceThresholdMinutes:
          (json['absenceThresholdMinutes'] as num?)?.toInt() ?? 60,
      autoGenerate: json['autoGenerate'] as bool? ?? false,
    );
  }

  factory TempuraTlDigestSettings.decode(String value) {
    try {
      return TempuraTlDigestSettings.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
    } catch (_) {
      return const TempuraTlDigestSettings();
    }
  }

  String encode() => jsonEncode(toJson());
}

class const TempuraTlDigestActivity({
  final int? lastSeenAt,
  final int? pendingSince,
  final int? pendingUntil,
  final List<(int, int)> autoGenerateSentWindows = const [],
}) {
  TempuraTlDigestActivity copyWith({
    Object? lastSeenAt = _sentinel,
    Object? pendingSince = _sentinel,
    Object? pendingUntil = _sentinel,
    List<(int, int)>? autoGenerateSentWindows,
  }) {
    return TempuraTlDigestActivity(
      lastSeenAt: identical(lastSeenAt, _sentinel)
          ? this.lastSeenAt
          : lastSeenAt as int?,
      pendingSince: identical(pendingSince, _sentinel)
          ? this.pendingSince
          : pendingSince as int?,
      pendingUntil: identical(pendingUntil, _sentinel)
          ? this.pendingUntil
          : pendingUntil as int?,
      autoGenerateSentWindows:
          autoGenerateSentWindows ?? this.autoGenerateSentWindows,
    );
  }

  static const _sentinel = Object();

  Map<String, dynamic> toJson() => {
    if (lastSeenAt != null) 'lastSeenAt': lastSeenAt,
    if (pendingSince != null) 'pendingSince': pendingSince,
    if (pendingUntil != null) 'pendingUntil': pendingUntil,
    'autoGenerateSentWindows': [
      for (final (since, until) in autoGenerateSentWindows)
        {'since': since, 'until': until},
    ],
  };

  factory TempuraTlDigestActivity.fromJson(Map<String, dynamic> json) {
    return TempuraTlDigestActivity(
      lastSeenAt:
          (json['lastSeenAt'] as num?)?.toInt() ??
          (json['lastActiveAt'] as num?)?.toInt(),
      pendingSince: (json['pendingSince'] as num?)?.toInt(),
      pendingUntil: (json['pendingUntil'] as num?)?.toInt(),
      autoGenerateSentWindows: switch (json['autoGenerateSentWindows']) {
        final List<dynamic> values => [
          for (final value in values)
            if (value case {'since': final num since, 'until': final num until})
              (since.toInt(), until.toInt()),
        ],
        _ => const [],
      },
    );
  }

  factory TempuraTlDigestActivity.decode(String value) {
    try {
      return TempuraTlDigestActivity.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
    } catch (_) {
      return const TempuraTlDigestActivity();
    }
  }

  String encode() => jsonEncode(toJson());
}
