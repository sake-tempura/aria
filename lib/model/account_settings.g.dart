// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AccountSettings _$AccountSettingsFromJson(
  Map<String, dynamic> json,
) => AccountSettings(
  keepCw: json['keepCw'] as bool? ?? true,
  rememberNoteVisibility: json['rememberNoteVisibility'] as bool? ?? false,
  defaultNoteVisibility:
      $enumDecodeNullable(
        _$NoteVisibilityEnumMap,
        json['defaultNoteVisibility'],
      ) ??
      NoteVisibility.public,
  defaultNoteLocalOnly: json['defaultNoteLocalOnly'] as bool? ?? false,
  rememberRenoteVisibility: json['rememberRenoteVisibility'] as bool? ?? false,
  defaultRenoteVisibility:
      $enumDecodeNullable(
        _$NoteVisibilityEnumMap,
        json['defaultRenoteVisibility'],
      ) ??
      NoteVisibility.public,
  defaultRenoteLocalOnly: json['defaultRenoteLocalOnly'] as bool? ?? false,
  reactionAcceptance: $enumDecodeNullable(
    _$ReactionAcceptanceEnumMap,
    json['reactionAcceptance'],
  ),
  visibility:
      $enumDecodeNullable(_$NoteVisibilityEnumMap, json['visibility']) ??
      NoteVisibility.public,
  localOnly: json['localOnly'] as bool? ?? false,
  renoteVisibility:
      $enumDecodeNullable(_$NoteVisibilityEnumMap, json['renoteVisibility']) ??
      NoteVisibility.public,
  renoteLocalOnly: json['renoteLocalOnly'] as bool? ?? false,
  pinnedEmojisForReaction:
      (json['pinnedEmojisForReaction'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      defaultPinnedEmojis,
  pinnedEmojis:
      (json['pinnedEmojis'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      defaultPinnedEmojis,
  recentlyUsedEmojis:
      (json['recentlyUsedEmojis'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  defaultReaction: json['defaultReaction'] as String?,
  uploadFolder: json['uploadFolder'] as String?,
  keepOriginalUploading: json['keepOriginalUploading'] as bool? ?? false,
  defaultImageCompressionLevel:
      $enumDecodeNullable(
        _$ImageCompressionLevelEnumMap,
        json['defaultImageCompressionLevel'],
      ) ??
      ImageCompressionLevel.medium,
  defaultVideoCompressionLevel:
      $enumDecodeNullable(
        _$ImageCompressionLevelEnumMap,
        json['defaultVideoCompressionLevel'],
      ) ??
      ImageCompressionLevel.medium,
  keepOriginalFilename: json['keepOriginalFilename'] as bool? ?? true,
  watermarkPresets:
      (json['watermarkPresets'] as List<dynamic>?)
          ?.map((e) => WatermarkPreset.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  defaultWatermarkPresetId: json['defaultWatermarkPresetId'] as String?,
  mutedWords:
      (json['mutedWords'] as List<dynamic>?)
          ?.map((e) => MuteWord.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  hardMutedWords:
      (json['hardMutedWords'] as List<dynamic>?)
          ?.map((e) => MuteWord.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  mutedEmojis:
      (json['mutedEmojis'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  recentlyUsedUsers:
      (json['recentlyUsedUsers'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  serverRecommendedPreferencesDismissedHash:
      json['serverRecommendedPreferencesDismissedHash'] as String?,
  hashtags:
      (json['hashtags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  postFormHashtags:
      (json['postFormHashtags'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  defaultScheduledNoteDelete:
      json['defaultScheduledNoteDelete'] as bool? ?? false,
  defaultScheduledNoteDeleteTime:
      (json['defaultScheduledNoteDeleteTime'] as num?)?.toInt() ?? 86400000,
);

Map<String, dynamic> _$AccountSettingsToJson(
  AccountSettings instance,
) => <String, dynamic>{
  'keepCw': instance.keepCw,
  'rememberNoteVisibility': instance.rememberNoteVisibility,
  'defaultNoteVisibility':
      _$NoteVisibilityEnumMap[instance.defaultNoteVisibility]!,
  'defaultNoteLocalOnly': instance.defaultNoteLocalOnly,
  'rememberRenoteVisibility': instance.rememberRenoteVisibility,
  'defaultRenoteVisibility':
      _$NoteVisibilityEnumMap[instance.defaultRenoteVisibility]!,
  'defaultRenoteLocalOnly': instance.defaultRenoteLocalOnly,
  'reactionAcceptance':
      ?_$ReactionAcceptanceEnumMap[instance.reactionAcceptance],
  'visibility': _$NoteVisibilityEnumMap[instance.visibility]!,
  'localOnly': instance.localOnly,
  'renoteVisibility': _$NoteVisibilityEnumMap[instance.renoteVisibility]!,
  'renoteLocalOnly': instance.renoteLocalOnly,
  'pinnedEmojisForReaction': instance.pinnedEmojisForReaction,
  'pinnedEmojis': instance.pinnedEmojis,
  'recentlyUsedEmojis': instance.recentlyUsedEmojis,
  'defaultReaction': ?instance.defaultReaction,
  'uploadFolder': ?instance.uploadFolder,
  'keepOriginalUploading': instance.keepOriginalUploading,
  'defaultImageCompressionLevel':
      _$ImageCompressionLevelEnumMap[instance.defaultImageCompressionLevel]!,
  'defaultVideoCompressionLevel':
      _$ImageCompressionLevelEnumMap[instance.defaultVideoCompressionLevel]!,
  'keepOriginalFilename': instance.keepOriginalFilename,
  'watermarkPresets': instance.watermarkPresets.map((e) => e.toJson()).toList(),
  'defaultWatermarkPresetId': ?instance.defaultWatermarkPresetId,
  'mutedWords': instance.mutedWords.map((e) => e.toJson()).toList(),
  'hardMutedWords': instance.hardMutedWords.map((e) => e.toJson()).toList(),
  'mutedEmojis': instance.mutedEmojis,
  'recentlyUsedUsers': instance.recentlyUsedUsers,
  'serverRecommendedPreferencesDismissedHash':
      ?instance.serverRecommendedPreferencesDismissedHash,
  'hashtags': instance.hashtags,
  'postFormHashtags': instance.postFormHashtags,
  'defaultScheduledNoteDelete': instance.defaultScheduledNoteDelete,
  'defaultScheduledNoteDeleteTime': instance.defaultScheduledNoteDeleteTime,
};

const _$NoteVisibilityEnumMap = {
  NoteVisibility.public: 'public',
  NoteVisibility.publicNonLtl: 'public_non_ltl',
  NoteVisibility.home: 'home',
  NoteVisibility.followers: 'followers',
  NoteVisibility.specified: 'specified',
};

const _$ReactionAcceptanceEnumMap = {
  ReactionAcceptance.likeOnlyForRemote: 'likeOnlyForRemote',
  ReactionAcceptance.nonSensitiveOnly: 'nonSensitiveOnly',
  ReactionAcceptance.nonSensitiveOnlyForLocalLikeOnlyForRemote:
      'nonSensitiveOnlyForLocalLikeOnlyForRemote',
  ReactionAcceptance.likeOnly: 'likeOnly',
};

const _$ImageCompressionLevelEnumMap = {
  ImageCompressionLevel.none: 'none',
  ImageCompressionLevel.low: 'low',
  ImageCompressionLevel.medium: 'medium',
  ImageCompressionLevel.high: 'high',
};
