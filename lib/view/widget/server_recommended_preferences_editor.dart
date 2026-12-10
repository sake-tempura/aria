import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/image_compression_level.dart';
import '../../provider/account_settings_notifier_provider.dart';
import '../../provider/external_info_settings_notifier_provider.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../provider/post_notifier_provider.dart';
import '../../provider/server_recommended_preferences_provider.dart';
import '../../util/compress_image.dart';
import '../../util/show_toast.dart';

class const ServerRecommendedPreferencesEditor({
  super.key,
  required final Account account,
  required final List<ServerRecommendedPreference> entries,
  final void Function()? onApplied,
}) extends HookConsumerWidget {
  String _label(String key) {
    return switch (key) {
      'enableReactionConfirm' => t.aria.confirmBeforeReact,
      'enableLikeConfirm' => t.aria.confirmBeforeLike,
      'disableNoteNyaize' => t.aria.disableNoteNyaize,
      'useNoteVisibilityColoring' => t.aria.noteVisibilityColoring,
      'showInstanceTickerSoftwareName' => t.aria.showInstanceTickerSoftwareName,
      'showInstanceTickerVersion' => t.aria.showInstanceTickerVersion,
      'hideLocalTimeLine' => t.aria.hideLocalTimeLine,
      'hideSocialTimeLine' => t.aria.hideSocialTimeLine,
      'hideGlobalTimeLine' => t.aria.hideGlobalTimeLine,
      'hideLists' => t.aria.hideLists,
      'hideAntennas' => t.aria.hideAntennas,
      'hideChannel' => t.aria.hideChannel,
      'collapseRenotes' => t.misskey.collapseRenotes,
      'enableViewedRenotes' => t.aria.enableViewedRenotes,
      'highlightSensitiveMedia' => t.misskey.highlightSensitiveMedia,
      'useGroupedNotifications' => t.misskey.useGroupedNotifications,
      'directRenote' => t.aria.directRenote,
      'anonymizeMutedUsers' => t.aria.anonymizeMutedUsers,
      'reactionChecksMuting' => t.aria.reactionChecksMuting,
      'instanceTicker' => t.misskey.instanceTicker,
      'defaultNoteVisibility' => t.misskey.defaultNoteVisibility,
      'defaultNoteLocalOnly' => t.misskey.visibility_.disableFederation,
      'rememberNoteVisibility' => t.misskey.rememberNoteVisibility,
      'defaultScheduledNoteDelete' => t.aria.defaultScheduledNoteDelete,
      'defaultScheduledNoteDeleteTime' => t.aria.defaultScheduledNoteDeleteTime,
      'defaultImageCompressionLevel' => t.misskey.defaultImageCompressionLevel,
      'defaultVideoCompressionLevel' => t.aria.defaultVideoCompressionLevel,
      'defaultFxTwitterEmbedProvider' => t.aria.defaultFxTwitterEmbedProvider,
      'useTextAreaAutoSize' => t.aria.textAreaAutoResize,
      'chooseFileFrom' => t.aria.chooseFileFrom,
      'earthquakeWarningNotificationStyle' =>
        t.aria.earthquakeWarningNotificationStyle,
      'enableEarthquakeWarningTts' => t.aria.earthquakeWarningEnableTts,
      'enableTsunamiWarning' => t.aria.earthquakeWarningTsunamiWarning,
      'enableEarthquakeInfoNotification' =>
        t.aria.earthquakeWarningEarthquakeInfoNotification,
      _ => key,
    };
  }

  String _formatValue(String key, Object? value) {
    if (value == null) {
      return key == 'defaultFxTwitterEmbedProvider'
          ? t.aria.defaultFxTwitterEmbedProviderDisabled
          : t.misskey.notSet;
    }
    if (value is bool) {
      return value ? t.misskey.enabled : t.misskey.disabled;
    }
    if (key == 'chooseFileFrom') {
      return switch (value) {
        'new' => t.aria.chooseFileFromNew,
        'old' => t.aria.chooseFileFromOld,
        _ => value.toString(),
      };
    }
    if (key == 'earthquakeWarningNotificationStyle') {
      return switch (value) {
        'simple' => t.aria.earthquakeWarningNotificationStyleSimple,
        'detailed' => t.aria.earthquakeWarningNotificationStyleDetailed,
        _ => t.aria.earthquakeWarningNotificationStyleStandard,
      };
    }
    if (key == 'instanceTicker') {
      return switch (value) {
        'none' => t.misskey.instanceTicker_.none,
        'remote' => t.misskey.instanceTicker_.remote,
        'always' => t.misskey.instanceTicker_.always,
        _ => value.toString(),
      };
    }
    if (key == 'defaultNoteVisibility') {
      return switch (value) {
        'public' => t.misskey.visibility_.public,
        'public_non_ltl' => t.aria.publicNonLtl,
        'home' => t.misskey.visibility_.home,
        'followers' => t.misskey.visibility_.followers,
        'specified' => t.misskey.visibility_.specified,
        _ => value.toString(),
      };
    }
    if (key == 'defaultImageCompressionLevel' ||
        key == 'defaultVideoCompressionLevel') {
      final level = ImageCompressionLevel.fromWireValue(value);
      if (level != null) return imageCompressionLevelLabel(level);
    }
    if (key == 'defaultScheduledNoteDeleteTime' && value is num) {
      final duration = Duration(milliseconds: value.toInt());
      final text = [
        if (duration.inDays > 0) '${duration.inDays}${t.misskey.time_.day}',
        if (duration.inHours % 24 > 0)
          '${duration.inHours % 24}${t.misskey.time_.hour}',
        if (duration.inMinutes % 60 > 0)
          '${duration.inMinutes % 60}${t.misskey.time_.minute}',
        if (duration.inSeconds % 60 > 0)
          '${duration.inSeconds % 60}${t.misskey.time_.second}',
      ].join(' ');
      return text.isEmpty ? '0${t.misskey.time_.second}' : text;
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final differingEntries = entries.where((entry) => entry.differs).toList();
    final entriesKey = differingEntries
        .map((entry) => '${entry.key}:${entry.value}:${entry.currentValue}')
        .join(',');
    final selectedKeys = useState(<String>{});
    final isApplying = useState(false);
    useEffect(() {
      selectedKeys.value = differingEntries.map((entry) => entry.key).toSet();
      return null;
    }, [entriesKey]);

    Future<void> apply() async {
      final selectedEntries = differingEntries
          .where((entry) => selectedKeys.value.contains(entry.key))
          .toList();
      if (selectedEntries.isEmpty) return;
      isApplying.value = true;
      try {
        await applyServerRecommendedPreferences(
          generalSettings: ref.read(generalSettingsNotifierProvider.notifier),
          accountSettings: ref.read(
            accountSettingsNotifierProvider(account).notifier,
          ),
          externalInfoSettings: ref.read(
            externalInfoSettingsNotifierProvider.notifier,
          ),
          entries: selectedEntries,
        );
        if (!context.mounted) return;
        final appliedKeys = selectedEntries.map((entry) => entry.key).toSet();
        final updatesVisibility =
            appliedKeys.contains('defaultNoteVisibility') ||
            appliedKeys.contains('rememberNoteVisibility');
        final updatesLocalOnly =
            appliedKeys.contains('defaultNoteLocalOnly') ||
            appliedKeys.contains('rememberNoteVisibility');
        if ((updatesVisibility || updatesLocalOnly) &&
            ref.read(postNotifierProvider(account).exists)) {
          ref
              .read(postNotifierProvider(account).notifier)
              .refreshDefaultVisibility(
                updateVisibility: updatesVisibility,
                updateLocalOnly: updatesLocalOnly,
              );
        }
        showToast(
          context: context,
          message: t.aria.serverRecommendedPreferencesApplied,
        );
        onApplied?.call();
      } finally {
        isApplying.value = false;
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final entry in differingEntries)
          CheckboxListTile(
            value: selectedKeys.value.contains(entry.key),
            onChanged: isApplying.value
                ? null
                : (checked) {
                    final next = {...selectedKeys.value};
                    if (checked ?? false) {
                      next.add(entry.key);
                    } else {
                      next.remove(entry.key);
                    }
                    selectedKeys.value = next;
                  },
            title: Text(_label(entry.key)),
            subtitle: Text(
              '${t.aria.serverRecommendedPreferencesCurrentValue}: '
              '${_formatValue(entry.key, entry.currentValue)} → '
              '${t.misskey.recommended}: '
              '${_formatValue(entry.key, entry.value)}',
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        const SizedBox(height: 8.0),
        FilledButton(
          onPressed: selectedKeys.value.isNotEmpty && !isApplying.value
              ? apply
              : null,
          child: isApplying.value
              ? const SizedBox.square(
                  dimension: 16.0,
                  child: CircularProgressIndicator(strokeWidth: 2.0),
                )
              : Text(t.aria.serverRecommendedPreferencesApplySelected),
        ),
      ],
    );
  }
}
