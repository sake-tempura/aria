import 'dart:convert';

import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/account.dart';
import '../model/account_settings.dart';
import '../model/external_info_settings.dart';
import '../model/general_settings.dart';
import '../model/image_compression_level.dart';
import '../util/fx_twitter.dart';
import 'account_settings_notifier_provider.dart';
import 'api/i_notifier_provider.dart';
import 'api/meta_notifier_provider.dart';
import 'external_info_settings_notifier_provider.dart';
import 'general_settings_notifier_provider.dart';

part 'server_recommended_preferences_provider.g.dart';

class const ServerRecommendedPreference({
  required final String key,
  required final Object? value,
  required final Object? currentValue,
}) {
  bool get differs {
    if (key == 'defaultFxTwitterEmbedProvider') {
      final recommendedValue = value;
      final currentValue = this.currentValue;
      final recommended = recommendedValue is String
          ? normalizeFxTwitterEmbedProvider(recommendedValue)
          : null;
      final current = currentValue is String
          ? normalizeFxTwitterEmbedProvider(currentValue)
          : null;
      return recommended != current;
    }
    return value != currentValue;
  }
}

class const ServerRecommendedPreferencesState({
  required final List<ServerRecommendedPreference> entries,
  required final String hash,
  required final String? dismissedHash,
}) {
  List<ServerRecommendedPreference> get differingEntries =>
      entries.where((entry) => entry.differs).toList();

  bool get shouldPrompt => differingEntries.isNotEmpty && dismissedHash != hash;
}

const _booleanKeys = {
  'enableReactionConfirm',
  'enableLikeConfirm',
  'disableNoteNyaize',
  'useNoteVisibilityColoring',
  'showInstanceTickerSoftwareName',
  'showInstanceTickerVersion',
  'hideLocalTimeLine',
  'hideSocialTimeLine',
  'hideGlobalTimeLine',
  'hideLists',
  'hideAntennas',
  'hideChannel',
  'collapseRenotes',
  'enableViewedRenotes',
  'highlightSensitiveMedia',
  'useGroupedNotifications',
  'defaultNoteLocalOnly',
  'rememberNoteVisibility',
  'directRenote',
  'anonymizeMutedUsers',
  'reactionChecksMuting',
  'defaultScheduledNoteDelete',
  'useTextAreaAutoSize',
  'enableEarthquakeWarningTts',
  'enableTsunamiWarning',
  'enableEarthquakeInfoNotification',
};

const _supportedKeys = {
  ..._booleanKeys,
  'instanceTicker',
  'defaultNoteVisibility',
  'defaultScheduledNoteDeleteTime',
  'defaultImageCompressionLevel',
  'defaultVideoCompressionLevel',
  'defaultFxTwitterEmbedProvider',
  'chooseFileFrom',
  'earthquakeWarningNotificationStyle',
};

const _externalInfoPreferenceKeys = {
  'earthquakeWarningNotificationStyle',
  'enableEarthquakeWarningTts',
  'enableTsunamiWarning',
  'enableEarthquakeInfoNotification',
};

String _visibilityToWireValue(NoteVisibility visibility) {
  return switch (visibility) {
    NoteVisibility.publicNonLtl => 'public_non_ltl',
    _ => visibility.name,
  };
}

NoteVisibility? _visibilityFromWireValue(Object value) {
  return switch (value) {
    'public' => NoteVisibility.public,
    'public_non_ltl' => NoteVisibility.publicNonLtl,
    'home' => NoteVisibility.home,
    'followers' => NoteVisibility.followers,
    'specified' => NoteVisibility.specified,
    _ => null,
  };
}

Object? _currentWireValue(
  String key,
  GeneralSettings generalSettings,
  AccountSettings accountSettings,
  ExternalInfoSettings? externalInfoSettings,
) {
  return switch (key) {
    'enableReactionConfirm' => generalSettings.confirmBeforeReact,
    'enableLikeConfirm' => generalSettings.confirmBeforeLike,
    'disableNoteNyaize' => generalSettings.disableNoteNyaize,
    'useNoteVisibilityColoring' => generalSettings.useNoteVisibilityColoring,
    'showInstanceTickerSoftwareName' =>
      generalSettings.showInstanceTickerSoftwareName,
    'showInstanceTickerVersion' => generalSettings.showInstanceTickerVersion,
    'hideLocalTimeLine' => generalSettings.hideLocalTimeLine,
    'hideSocialTimeLine' => generalSettings.hideSocialTimeLine,
    'hideGlobalTimeLine' => generalSettings.hideGlobalTimeLine,
    'hideLists' => generalSettings.hideLists,
    'hideAntennas' => generalSettings.hideAntennas,
    'hideChannel' => generalSettings.hideChannel,
    'collapseRenotes' => generalSettings.collapseRenotes,
    'enableViewedRenotes' => generalSettings.enableViewedRenotes,
    'highlightSensitiveMedia' => generalSettings.highlightSensitiveMedia,
    'useGroupedNotifications' => generalSettings.useGroupedNotifications,
    'directRenote' => generalSettings.directRenote,
    'anonymizeMutedUsers' => generalSettings.anonymizeMutedUsers,
    'reactionChecksMuting' => generalSettings.reactionChecksMuting,
    'useTextAreaAutoSize' => generalSettings.useTextAreaAutoSize,
    'chooseFileFrom' => switch (generalSettings.chooseFileFrom) {
      ChooseFileFrom.newDialog => 'new',
      ChooseFileFrom.oldDialog => 'old',
    },
    'instanceTicker' => generalSettings.instanceTicker.name,
    'defaultNoteVisibility' => _visibilityToWireValue(
      accountSettings.defaultNoteVisibility,
    ),
    'defaultNoteLocalOnly' => accountSettings.defaultNoteLocalOnly,
    'rememberNoteVisibility' => accountSettings.rememberNoteVisibility,
    'defaultScheduledNoteDelete' => accountSettings.defaultScheduledNoteDelete,
    'defaultScheduledNoteDeleteTime' =>
      accountSettings.defaultScheduledNoteDeleteTime,
    'defaultImageCompressionLevel' =>
      (accountSettings.keepOriginalUploading
              ? ImageCompressionLevel.none
              : accountSettings.defaultImageCompressionLevel)
          .wireValue,
    'defaultVideoCompressionLevel' =>
      accountSettings.defaultVideoCompressionLevel.wireValue,
    'defaultFxTwitterEmbedProvider' =>
      generalSettings.enableFxTwitterEmbed
          ? generalSettings.defaultFxTwitterEmbedProvider
          : null,
    'earthquakeWarningNotificationStyle' =>
      externalInfoSettings?.earthquakeWarningNotificationStyle,
    'enableEarthquakeWarningTts' =>
      externalInfoSettings?.enableEarthquakeWarningTts,
    'enableTsunamiWarning' => externalInfoSettings?.enableTsunamiWarning,
    'enableEarthquakeInfoNotification' =>
      externalInfoSettings?.enableEarthquakeInfoNotification,
    _ => null,
  };
}

bool _isValidValue(String key, Object? value, bool canPublicNonLtlNote) {
  if (!_supportedKeys.contains(key)) return false;
  if (key == 'defaultFxTwitterEmbedProvider') {
    return value == null ||
        (value is String && normalizeFxTwitterEmbedProvider(value) != null);
  }
  if (value == null) return false;
  if (_booleanKeys.contains(key)) return value is bool;
  return switch (key) {
    'instanceTicker' =>
      value == 'none' || value == 'remote' || value == 'always',
    'defaultNoteVisibility' =>
      _visibilityFromWireValue(value) != null &&
          (value != 'public_non_ltl' || canPublicNonLtlNote),
    'defaultScheduledNoteDeleteTime' =>
      value is num && value >= 1 && value % 1 == 0,
    'defaultImageCompressionLevel' =>
      ImageCompressionLevel.fromWireValue(value) != null,
    'defaultVideoCompressionLevel' =>
      ImageCompressionLevel.fromWireValue(value) != null,
    'chooseFileFrom' => value == 'new' || value == 'old',
    'earthquakeWarningNotificationStyle' =>
      value == 'simple' || value == 'standard' || value == 'detailed',
    _ => false,
  };
}

String _hashEntries(List<ServerRecommendedPreference> entries) {
  final sorted = [...entries]..sort((a, b) => a.key.compareTo(b.key));
  final canonical = jsonEncode(
    sorted.map((entry) => [entry.key, entry.value]).toList(),
  );
  var hash = 0x811c9dc5;
  for (var i = 0; i < canonical.length; i++) {
    hash ^= canonical.codeUnitAt(i);
    hash = (hash * 16777619) & 0xffffffff;
  }
  return hash.toRadixString(36);
}

@riverpod
ServerRecommendedPreferencesState? serverRecommendedPreferences(
  Ref ref,
  Account account,
) {
  if (account.isGuest) return null;
  final meta = ref.watch(metaNotifierProvider(account.host)).value;
  if (meta == null || meta.recommendedClientPreferences.isEmpty) return null;
  final generalSettings = ref.watch(generalSettingsNotifierProvider);
  final accountSettings = ref.watch(accountSettingsNotifierProvider(account));
  final externalInfoSettings =
      meta.recommendedClientPreferences.any(
        (item) => _externalInfoPreferenceKeys.contains(item.key),
      )
      ? ref.watch(externalInfoSettingsNotifierProvider)
      : null;
  final i = ref.watch(iNotifierProvider(account));
  if (!i.hasValue &&
      !i.hasError &&
      meta.recommendedClientPreferences.any(
        (item) =>
            item.key == 'defaultNoteVisibility' &&
            item.value == 'public_non_ltl',
      )) {
    return null;
  }
  final canPublicNonLtlNote = i.value?.policies?.canPublicNonLtlNote ?? false;
  final entries = <ServerRecommendedPreference>[];
  final seen = <String>{};
  for (final item in meta.recommendedClientPreferences) {
    if (seen.contains(item.key)) continue;
    final value = item.value;
    if (!_isValidValue(item.key, value, canPublicNonLtlNote)) continue;
    seen.add(item.key);
    entries.add(
      ServerRecommendedPreference(
        key: item.key,
        value: value,
        currentValue: _currentWireValue(
          item.key,
          generalSettings,
          accountSettings,
          externalInfoSettings,
        ),
      ),
    );
  }
  if (entries.isEmpty) return null;
  return ServerRecommendedPreferencesState(
    entries: entries,
    hash: _hashEntries(entries),
    dismissedHash: accountSettings.serverRecommendedPreferencesDismissedHash,
  );
}

Future<void> applyServerRecommendedPreferences({
  required GeneralSettingsNotifier generalSettings,
  required AccountSettingsNotifier accountSettings,
  required ExternalInfoSettingsNotifier externalInfoSettings,
  required Iterable<ServerRecommendedPreference> entries,
}) async {
  for (final entry in entries) {
    if (entry.key == 'defaultFxTwitterEmbedProvider') {
      final provider = entry.value as String?;
      if (provider == null) {
        await generalSettings.setEnableFxTwitterEmbed(false);
      } else {
        await generalSettings.setEnableFxTwitterEmbed(true);
        await generalSettings.setDefaultFxTwitterEmbedProvider(
          normalizeFxTwitterEmbedProvider(provider)!,
        );
      }
      continue;
    }
    final value = entry.value!;
    switch (entry.key) {
      case 'enableReactionConfirm':
        await generalSettings.setConfirmBeforeReact(value as bool);
      case 'enableLikeConfirm':
        await generalSettings.setConfirmBeforeLike(value as bool);
      case 'disableNoteNyaize':
        await generalSettings.setDisableNoteNyaize(value as bool);
      case 'useNoteVisibilityColoring':
        await generalSettings.setUseNoteVisibilityColoring(value as bool);
      case 'showInstanceTickerSoftwareName':
        await generalSettings.setShowInstanceTickerSoftwareName(value as bool);
      case 'showInstanceTickerVersion':
        await generalSettings.setShowInstanceTickerVersion(value as bool);
      case 'hideLocalTimeLine':
        await generalSettings.setHideLocalTimeLine(value as bool);
      case 'hideSocialTimeLine':
        await generalSettings.setHideSocialTimeLine(value as bool);
      case 'hideGlobalTimeLine':
        await generalSettings.setHideGlobalTimeLine(value as bool);
      case 'hideLists':
        await generalSettings.setHideLists(value as bool);
      case 'hideAntennas':
        await generalSettings.setHideAntennas(value as bool);
      case 'hideChannel':
        await generalSettings.setHideChannel(value as bool);
      case 'collapseRenotes':
        await generalSettings.setCollapseRenotes(value as bool);
      case 'enableViewedRenotes':
        await generalSettings.setEnableViewedRenotes(value as bool);
      case 'highlightSensitiveMedia':
        await generalSettings.setHighlightSensitiveMedia(value as bool);
      case 'useGroupedNotifications':
        await generalSettings.setUseGroupedNotifications(value as bool);
      case 'directRenote':
        await generalSettings.setDirectRenote(value as bool);
      case 'anonymizeMutedUsers':
        await generalSettings.setAnonymizeMutedUsers(value as bool);
      case 'reactionChecksMuting':
        await generalSettings.setReactionChecksMuting(value as bool);
      case 'useTextAreaAutoSize':
        await generalSettings.setUseTextAreaAutoSize(value as bool);
      case 'chooseFileFrom':
        await generalSettings.setChooseFileFrom(
          value == 'new' ? ChooseFileFrom.newDialog : ChooseFileFrom.oldDialog,
        );
      case 'instanceTicker':
        await generalSettings.setInstanceTicker(
          InstanceTicker.values.asNameMap()[value]!,
        );
      case 'defaultNoteVisibility':
        await accountSettings.setDefaultNoteVisibility(
          _visibilityFromWireValue(value)!,
        );
      case 'defaultNoteLocalOnly':
        await accountSettings.setDefaultNoteLocalOnly(value as bool);
      case 'rememberNoteVisibility':
        await accountSettings.setRememberNoteVisibility(value as bool);
      case 'defaultScheduledNoteDelete':
        await accountSettings.setDefaultScheduledNoteDelete(value as bool);
      case 'defaultScheduledNoteDeleteTime':
        await accountSettings.setDefaultScheduledNoteDeleteTime(
          (value as num).toInt(),
        );
      case 'defaultImageCompressionLevel':
        await accountSettings.setDefaultImageCompressionLevel(
          ImageCompressionLevel.fromWireValue(value)!,
        );
      case 'defaultVideoCompressionLevel':
        await accountSettings.setDefaultVideoCompressionLevel(
          ImageCompressionLevel.fromWireValue(value)!,
        );
      case 'earthquakeWarningNotificationStyle':
        await externalInfoSettings.update(
          (settings) => settings.copyWith(
            earthquakeWarningNotificationStyle: value as String,
          ),
        );
      case 'enableEarthquakeWarningTts':
        await externalInfoSettings.update(
          (settings) =>
              settings.copyWith(enableEarthquakeWarningTts: value as bool),
        );
      case 'enableTsunamiWarning':
        await externalInfoSettings.update(
          (settings) => settings.copyWith(enableTsunamiWarning: value as bool),
        );
      case 'enableEarthquakeInfoNotification':
        await externalInfoSettings.update(
          (settings) => settings.copyWith(
            enableEarthquakeInfoNotification: value as bool,
          ),
        );
    }
  }
}
