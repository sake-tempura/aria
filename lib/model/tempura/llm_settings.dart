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

const tempuraLlmSystemPromptKey = 'system';
const tempuraLlmNoteSummaryPromptKey = 'noteSummary';
const tempuraLlmProfileSummaryPromptKey = 'profileSummary';
const tempuraLlmNoteLongPromptKey = 'noteLong';
const tempuraLlmNoteShortPromptKey = 'noteShort';
const tempuraLlmNoteSimplePromptKey = 'noteSimple';
const tempuraLlmNoteCasualPromptKey = 'noteCasual';
const tempuraLlmNoteProfessionalPromptKey = 'noteProfessional';
const tempuraLlmNoteCatPromptKey = 'noteCat';
const tempuraLlmNoteCustomPromptKey = 'noteCustom';

const tempuraLlmTransformationPromptKeys = [
  tempuraLlmNoteLongPromptKey,
  tempuraLlmNoteShortPromptKey,
  tempuraLlmNoteSimplePromptKey,
  tempuraLlmNoteCasualPromptKey,
  tempuraLlmNoteProfessionalPromptKey,
  tempuraLlmNoteCatPromptKey,
  tempuraLlmNoteCustomPromptKey,
];

const tempuraLlmDefaultPrompts = {
  tempuraLlmSystemPromptKey:
      'リスト記法は対応しておらず、パーサーが壊れるため使用禁止です。列挙する場合は「・」を使ってください。',
  tempuraLlmNoteSummaryPromptKey: 'あなたはSNS投稿の要約アシスタントです。投稿の要点を3文以内でまとめてください。専門用語や固有名詞はそのまま使います。前置きや説明を出力せず、要約本文のみを出力してください。',
  tempuraLlmProfileSummaryPromptKey: 'プロフィール情報と投稿からこのユーザーの特徴を簡潔に教えて。',
  tempuraLlmNoteLongPromptKey: '以下の文章を長文にしてください。',
  tempuraLlmNoteShortPromptKey: '以下の文章を短文にしてください。',
  tempuraLlmNoteSimplePromptKey: '以下の文章を簡潔にしてください。',
  tempuraLlmNoteCasualPromptKey: '以下の文章をカジュアルにしてください。',
  tempuraLlmNoteProfessionalPromptKey: '以下の文章を専門的にしてください。',
  tempuraLlmNoteCatPromptKey: '以下の文章を猫っぽくしてください。',
  tempuraLlmNoteCustomPromptKey: '',
};

String tempuraLlmPrompt(TempuraLlmSettings settings, String key) {
  final override = settings.promptOverrides[key];
  if (override != null) return override;
  return tempuraLlmDefaultPrompts[key] ?? '';
}

String tempuraLlmPromptWithSystem(TempuraLlmSettings settings, String prompt) {
  final systemPrompt = tempuraLlmPrompt(
    settings,
    tempuraLlmSystemPromptKey,
  ).trim();
  if (systemPrompt.isEmpty) return prompt;
  if (prompt.trim().isEmpty) return systemPrompt;
  return '$prompt\n\n$systemPrompt';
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
  final int? seed,
  final String reasoningEffort = '',
  final String additionalParametersJson = '',
  final Map<String, String> promptOverrides = const {},
  final bool useMedia = true,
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
    Object? seed = _sentinel,
    String? reasoningEffort,
    String? additionalParametersJson,
    Map<String, String>? promptOverrides,
    bool? useMedia,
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
      seed: identical(seed, _sentinel) ? this.seed : seed as int?,
      reasoningEffort: reasoningEffort ?? this.reasoningEffort,
      additionalParametersJson:
          additionalParametersJson ?? this.additionalParametersJson,
      promptOverrides: promptOverrides ?? this.promptOverrides,
      useMedia: useMedia ?? this.useMedia,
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
    if (seed != null) 'seed': seed,
    'reasoningEffort': reasoningEffort,
    'additionalParametersJson': additionalParametersJson,
    'promptOverrides': promptOverrides,
    'useMedia': useMedia,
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
      seed: (json['seed'] as num?)?.toInt(),
      reasoningEffort: json['reasoningEffort'] as String? ?? '',
      additionalParametersJson:
          json['additionalParametersJson'] as String? ?? '',
      promptOverrides: switch (json['promptOverrides']) {
        final Map<String, dynamic> overrides => {
          for (final MapEntry(:key, :value) in overrides.entries)
            if (value is String) key: value,
        },
        _ => const {},
      },
      useMedia: json['useMedia'] as bool? ?? true,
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
