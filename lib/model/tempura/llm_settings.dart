import 'dart:convert';

import '../tempura_capabilities.dart';

enum TempuraLlmMode { server, direct, serverRelayedUser }

bool isUserConfiguredLlmMode(TempuraLlmMode? mode) {
  return mode == TempuraLlmMode.direct ||
      mode == TempuraLlmMode.serverRelayedUser;
}

bool canUseLlmMode(TempuraLlmMode? mode, TempuraCapabilities? capabilities) {
  return switch (mode) {
    TempuraLlmMode.direct => true,
    TempuraLlmMode.serverRelayedUser => capabilities?.relayedUserLlm ?? false,
    TempuraLlmMode.server => capabilities?.serverLlm ?? false,
    null => false,
  };
}

class const TempuraLlmSettings({
  final TempuraLlmMode mode = TempuraLlmMode.server,
  final String baseUrl = '',
  final String model = '',
  final double? temperature,
  final int? maxOutputTokens,
  final double? topP,
  final double? presencePenalty,
  final double? frequencyPenalty,
  final String additionalParametersJson = '',
  final bool assumeImageInputCapable = false,
  final DateTime? privacyAcknowledgedAt,
  final DateTime? serverRelayedAcknowledgedAt,
}) {
  TempuraLlmSettings copyWith({
    TempuraLlmMode? mode,
    String? baseUrl,
    String? model,
    Object? temperature = _sentinel,
    Object? maxOutputTokens = _sentinel,
    Object? topP = _sentinel,
    Object? presencePenalty = _sentinel,
    Object? frequencyPenalty = _sentinel,
    String? additionalParametersJson,
    bool? assumeImageInputCapable,
    Object? privacyAcknowledgedAt = _sentinel,
    Object? serverRelayedAcknowledgedAt = _sentinel,
  }) {
    return TempuraLlmSettings(
      mode: mode ?? this.mode,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      temperature: identical(temperature, _sentinel)
          ? this.temperature
          : temperature as double?,
      maxOutputTokens: identical(maxOutputTokens, _sentinel)
          ? this.maxOutputTokens
          : maxOutputTokens as int?,
      topP: identical(topP, _sentinel) ? this.topP : topP as double?,
      presencePenalty: identical(presencePenalty, _sentinel)
          ? this.presencePenalty
          : presencePenalty as double?,
      frequencyPenalty: identical(frequencyPenalty, _sentinel)
          ? this.frequencyPenalty
          : frequencyPenalty as double?,
      additionalParametersJson:
          additionalParametersJson ?? this.additionalParametersJson,
      assumeImageInputCapable:
          assumeImageInputCapable ?? this.assumeImageInputCapable,
      privacyAcknowledgedAt: identical(privacyAcknowledgedAt, _sentinel)
          ? this.privacyAcknowledgedAt
          : privacyAcknowledgedAt as DateTime?,
      serverRelayedAcknowledgedAt:
          identical(serverRelayedAcknowledgedAt, _sentinel)
          ? this.serverRelayedAcknowledgedAt
          : serverRelayedAcknowledgedAt as DateTime?,
    );
  }

  static const _sentinel = Object();

  Map<String, dynamic> toJson() => {
    'mode': mode.name,
    'baseUrl': baseUrl,
    'model': model,
    if (temperature != null) 'temperature': temperature,
    if (maxOutputTokens != null) 'maxOutputTokens': maxOutputTokens,
    if (topP != null) 'topP': topP,
    if (presencePenalty != null) 'presencePenalty': presencePenalty,
    if (frequencyPenalty != null) 'frequencyPenalty': frequencyPenalty,
    'additionalParametersJson': additionalParametersJson,
    'assumeImageInputCapable': assumeImageInputCapable,
    if (privacyAcknowledgedAt != null)
      'privacyAcknowledgedAt': privacyAcknowledgedAt!.toIso8601String(),
    if (serverRelayedAcknowledgedAt != null)
      'serverRelayedAcknowledgedAt': serverRelayedAcknowledgedAt!
          .toIso8601String(),
  };

  // ignore: unnecessary_type_name_in_constructor
  factory TempuraLlmSettings.fromJson(Map<String, dynamic> json) {
    return TempuraLlmSettings(
      mode:
          TempuraLlmMode.values.asNameMap()[json['mode']] ??
          TempuraLlmMode.server,
      baseUrl: json['baseUrl'] as String? ?? '',
      model: json['model'] as String? ?? '',
      temperature: (json['temperature'] as num?)?.toDouble(),
      maxOutputTokens: (json['maxOutputTokens'] as num?)?.toInt(),
      topP: (json['topP'] as num?)?.toDouble(),
      presencePenalty: (json['presencePenalty'] as num?)?.toDouble(),
      frequencyPenalty: (json['frequencyPenalty'] as num?)?.toDouble(),
      additionalParametersJson:
          json['additionalParametersJson'] as String? ?? '',
      assumeImageInputCapable:
          json['assumeImageInputCapable'] as bool? ?? false,
      privacyAcknowledgedAt: json['privacyAcknowledgedAt'] is String
          ? DateTime.tryParse(json['privacyAcknowledgedAt'] as String)
          : null,
      serverRelayedAcknowledgedAt: json['serverRelayedAcknowledgedAt'] is String
          ? DateTime.tryParse(json['serverRelayedAcknowledgedAt'] as String)
          : null,
    );
  }

  // ignore: unnecessary_type_name_in_constructor
  factory TempuraLlmSettings.decode(String value) {
    try {
      return TempuraLlmSettings.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
    } catch (_) {
      return const TempuraLlmSettings();
    }
  }

  String encode() => jsonEncode(toJson());
}
