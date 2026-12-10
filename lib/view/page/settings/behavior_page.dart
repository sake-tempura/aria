import 'dart:math';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../constant/max_content_width.dart';
import '../../../i18n/strings.g.dart';
import '../../../model/database/riverpod_storage_item.dart';
import '../../../model/general_settings.dart';
import '../../../provider/cache_manager_provider.dart';
import '../../../provider/cache_size_provider.dart';
import '../../../provider/general_settings_notifier_provider.dart';
import '../../../provider/isar_provider.dart';
import '../../../util/future_with_dialog.dart';
import '../../../util/pretty_bytes.dart';
import '../../dialog/radio_dialog.dart';
import '../../dialog/text_field_dialog.dart';
import '../../widget/general_settings_scaffold.dart';
import '../../widget/post_form_actions_editor.dart';

double _minFlingFactorToSensitivity(double minFlingFactor) {
  return pow(maxTimelinesPageMinFlingFactor - minFlingFactor, 2).toDouble();
}

double _sensitivityToMinFlingFactor(double sensitivity) {
  return maxTimelinesPageMinFlingFactor - sqrt(sensitivity);
}

class const BehaviorPage({super.key}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(generalSettingsNotifierProvider);
    final cacheSize = ref.watch(cacheSizeProvider);
    final sqrtStiffness = useState(
      sqrt(
        clampDouble(
          settings.timelinesPageSpringStiffness,
          0.0,
          maxTimelinesPageSpringStiffness,
        ),
      ),
    );
    final sensitivity = useState(
      clampDouble(
        _minFlingFactorToSensitivity(settings.timelinesPageMinFlingFactor),
        0.0,
        _minFlingFactorToSensitivity(0.0),
      ),
    );

    final hiddenTimelineSettings =
        <
          ({
            String label,
            String description,
            bool value,
            void Function(bool) onChanged,
          })
        >[
          (
            label: t.aria.hideLocalTimeLine,
            description: t.aria.hideLocalTimeLineDescription,
            value: settings.hideLocalTimeLine,
            onChanged: (value) => ref
                .read(generalSettingsNotifierProvider.notifier)
                .setHideLocalTimeLine(value),
          ),
          (
            label: t.aria.hideSocialTimeLine,
            description: t.aria.hideSocialTimeLineDescription,
            value: settings.hideSocialTimeLine,
            onChanged: (value) => ref
                .read(generalSettingsNotifierProvider.notifier)
                .setHideSocialTimeLine(value),
          ),
          (
            label: t.aria.hideGlobalTimeLine,
            description: t.aria.hideGlobalTimeLineDescription,
            value: settings.hideGlobalTimeLine,
            onChanged: (value) => ref
                .read(generalSettingsNotifierProvider.notifier)
                .setHideGlobalTimeLine(value),
          ),
          (
            label: t.aria.hideLists,
            description: t.aria.hideListsDescription,
            value: settings.hideLists,
            onChanged: (value) => ref
                .read(generalSettingsNotifierProvider.notifier)
                .setHideLists(value),
          ),
          (
            label: t.aria.hideAntennas,
            description: t.aria.hideAntennasDescription,
            value: settings.hideAntennas,
            onChanged: (value) => ref
                .read(generalSettingsNotifierProvider.notifier)
                .setHideAntennas(value),
          ),
          (
            label: t.aria.hideChannel,
            description: t.aria.hideChannelDescription,
            value: settings.hideChannel,
            onChanged: (value) => ref
                .read(generalSettingsNotifierProvider.notifier)
                .setHideChannel(value),
          ),
        ];

    return GeneralSettingsScaffold(
      appBar: AppBar(title: Text(t.misskey.behavior)),
      body: ListTileTheme(
        data: ListTileThemeData(
          tileColor: Theme.of(context).colorScheme.surface,
        ),
        child: ListView(
          children: [
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.misskey.enableInfiniteScroll),
                  value: settings.enableInfiniteScroll,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setEnableInfiniteScroll(value),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8.0),
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.enableNicknames),
                  subtitle: Text(t.aria.enableNicknamesDescription),
                  value: settings.nicknameEnabled,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setNicknameEnabled(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.reactionChecksMuting),
                  subtitle: Text(t.aria.reactionChecksMutingDescription),
                  value: settings.reactionChecksMuting,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setReactionChecksMuting(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.anonymizeMutedUsers),
                  subtitle: Text(t.aria.anonymizeMutedUsersDescription),
                  value: settings.anonymizeMutedUsers,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setAnonymizeMutedUsers(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.listenBrainzNoteFormat),
                  subtitle: Text(settings.listenbrainzNoteFormat),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showTextFieldDialog(
                      context,
                      title: Text(t.aria.listenBrainzNoteFormat),
                      initialText: settings.listenbrainzNoteFormat,
                      decoration: InputDecoration(
                        helperText: t.aria.listenBrainzNoteFormatDescription,
                      ),
                      minLines: 3,
                      maxLines: null,
                    );
                    if (result != null && result.trim().isNotEmpty) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setListenbrainzNoteFormat(result.trim());
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.listenBrainzNoteVisibility),
                  subtitle: Text(switch (settings.listenbrainzNoteVisibility) {
                    'public' => t.misskey.public,
                    'public_non_ltl' => t.aria.publicNonLtl,
                    'followers' => t.misskey.followers,
                    _ => t.misskey.home,
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showRadioDialog(
                      context,
                      title: Text(t.aria.listenBrainzNoteVisibility),
                      values: const [
                        'public',
                        'public_non_ltl',
                        'home',
                        'followers',
                      ],
                      initialValue: settings.listenbrainzNoteVisibility,
                      titleBuilder: (context, value) => Text(switch (value) {
                        'public' => t.misskey.public,
                        'public_non_ltl' => t.aria.publicNonLtl,
                        'followers' => t.misskey.followers,
                        _ => t.misskey.home,
                      }),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setListenbrainzNoteVisibility(result);
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.listenBrainzRefreshInterval),
                  subtitle: Text(
                    settings.listenbrainzRefreshIntervalSec.toString(),
                  ),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showTextFieldDialog(
                      context,
                      title: Text(t.aria.listenBrainzRefreshInterval),
                      initialText: settings.listenbrainzRefreshIntervalSec
                          .toString(),
                      keyboardType: TextInputType.number,
                    );
                    final value = int.tryParse(result ?? '');
                    if (value != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setListenbrainzRefreshIntervalSec(max(0, value));
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.misskey.keepScreenOn),
                  value: settings.keepScreenOn,
                  onChanged: (value) {
                    ref
                        .read(generalSettingsNotifierProvider.notifier)
                        .setKeepScreenOn(value);
                    WakelockPlus.toggle(enable: value);
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.openSensitiveMediaOnDoubleTap),
                  value: settings.openSensitiveMediaOnDoubleTap,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setOpenSensitiveMediaOnDoubleTap(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.noteTapAction),
                  subtitle: Text(switch (settings.noteTapAction) {
                    NoteActionType.none => t.misskey.doNothing,
                    NoteActionType.expand => t.aria.openNote,
                    NoteActionType.menu => t.aria.openMenu,
                    NoteActionType.reaction => t.misskey.doReaction,
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showRadioDialog(
                      context,
                      title: Text(t.aria.noteTapAction),
                      values: NoteActionType.values,
                      initialValue: settings.noteTapAction,
                      titleBuilder: (context, value) => Text(switch (value) {
                        NoteActionType.none => t.misskey.doNothing,
                        NoteActionType.expand => t.aria.openNote,
                        NoteActionType.menu => t.aria.openMenu,
                        NoteActionType.reaction => t.misskey.doReaction,
                      }),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setNoteTapAction(result);
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.noteDoubleTapAction),
                  subtitle: Text(switch (settings.noteDoubleTapAction) {
                    NoteActionType.none => t.misskey.doNothing,
                    NoteActionType.expand => t.aria.openNote,
                    NoteActionType.menu => t.aria.openMenu,
                    NoteActionType.reaction => t.misskey.doReaction,
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showRadioDialog(
                      context,
                      title: Text(t.aria.noteDoubleTapAction),
                      values: NoteActionType.values,
                      initialValue: settings.noteDoubleTapAction,
                      titleBuilder: (context, value) => Text(switch (value) {
                        NoteActionType.none => t.misskey.doNothing,
                        NoteActionType.expand => t.aria.openNote,
                        NoteActionType.menu => t.aria.openMenu,
                        NoteActionType.reaction => t.misskey.doReaction,
                      }),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setNoteDoubleTapAction(result);
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.noteLongPressAction),
                  subtitle: Text(switch (settings.noteLongPressAction) {
                    NoteActionType.none => t.misskey.doNothing,
                    NoteActionType.expand => t.aria.openNote,
                    NoteActionType.menu => t.aria.openMenu,
                    NoteActionType.reaction => t.misskey.doReaction,
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showRadioDialog(
                      context,
                      title: Text(t.aria.noteLongPressAction),
                      values: NoteActionType.values,
                      initialValue: settings.noteLongPressAction,
                      titleBuilder: (context, value) => Text(switch (value) {
                        NoteActionType.none => t.misskey.doNothing,
                        NoteActionType.expand => t.aria.openNote,
                        NoteActionType.menu => t.aria.openMenu,
                        NoteActionType.reaction => t.misskey.doReaction,
                      }),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setNoteLongPressAction(result);
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.confirmBeforePost),
                  value: settings.confirmBeforePost,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmBeforePost(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.confirmBeforeRenote),
                  value: settings.confirmBeforeRenote,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmBeforeRenote(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.confirmBeforeReact),
                  value: settings.confirmBeforeReact,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmBeforeReact(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.confirmBeforeLike),
                  value: settings.confirmBeforeLike,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmBeforeLike(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.confirmBeforeFollow),
                  value: settings.confirmBeforeFollow,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmBeforeFollow(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.confirmBeforePostingMediaWithoutComment),
                  value: settings.confirmBeforePostingMediaWithoutComment,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmBeforePostingMediaWithoutComment(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.misskey.confirmWhenRevealingSensitiveMedia),
                  value: settings.confirmWhenRevealingSensitiveMedia,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setConfirmWhenRevealingSensitiveMedia(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.hidePostFormAfterPost),
                  value: settings.hidePostFormAfterPost,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setHidePostFormAfterPost(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.textAreaAutoResize),
                  subtitle: Text(t.aria.textAreaAutoResizeDescription),
                  value: settings.useTextAreaAutoSize,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setUseTextAreaAutoSize(value),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.postFormActions),
                  subtitle: Text(t.aria.postFormActionsDescription),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () => showPostFormActionsEditor(context: context),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.chooseFileFrom),
                  subtitle: Text(switch (settings.chooseFileFrom) {
                    ChooseFileFrom.newDialog => t.aria.chooseFileFromNew,
                    ChooseFileFrom.oldDialog => t.aria.chooseFileFromOld,
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showRadioDialog(
                      context,
                      title: Text(t.aria.chooseFileFrom),
                      values: ChooseFileFrom.values,
                      initialValue: settings.chooseFileFrom,
                      titleBuilder: (context, value) => Text(switch (value) {
                        ChooseFileFrom.newDialog => t.aria.chooseFileFromNew,
                        ChooseFileFrom.oldDialog => t.aria.chooseFileFromOld,
                      }),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setChooseFileFrom(result);
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.webBrowser),
                  subtitle: Text(switch (settings.launchMode) {
                    LaunchMode.inAppBrowserView => t.aria.openInInternalBrowser,
                    LaunchMode.externalApplication =>
                      t.aria.openInExternalBrowser,
                    _ => '',
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showRadioDialog(
                      context,
                      title: Text(t.aria.webBrowser),
                      values: [
                        LaunchMode.inAppBrowserView,
                        LaunchMode.externalApplication,
                      ],
                      initialValue: settings.launchMode,
                      titleBuilder: (context, value) => Text(switch (value) {
                        LaunchMode.inAppBrowserView =>
                          t.aria.openInInternalBrowser,
                        LaunchMode.externalApplication =>
                          t.aria.openInExternalBrowser,
                        _ => '',
                      }),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setLaunchMode(result);
                    }
                  },
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.mediaSaveLocation),
                  subtitle: Text(
                    settings.mediaSaveLocation ?? t.misskey.notSet,
                  ),
                  trailing: const Icon(Icons.navigate_next),
                  onTap: () async {
                    final result = await showTextFieldDialog(
                      context,
                      title: Text(t.aria.mediaSaveLocation),
                      initialText: settings.mediaSaveLocation,
                      decoration: const InputDecoration(hintText: 'Aria'),
                    );
                    if (result != null) {
                      await ref
                          .read(generalSettingsNotifierProvider.notifier)
                          .setMediaSaveLocation(
                            result.isNotEmpty ? result : null,
                          );
                    }
                  },
                  shape: switch (defaultTargetPlatform) {
                    TargetPlatform.android || TargetPlatform.iOS => null,
                    _ => const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(8.0),
                      ),
                    ),
                  },
                ),
              ),
            ),
            if (defaultTargetPlatform == TargetPlatform.android)
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: FutureBuilder(
                    future: DeviceInfoPlugin().androidInfo,
                    builder: (context, snapshot) => SwitchListTile(
                      title: Text(t.aria.enablePredictiveBack),
                      value: settings.enablePredictiveBack,
                      onChanged: switch (snapshot.data?.version.sdkInt) {
                        final sdk? when sdk >= 34 =>
                          (value) => ref
                              .read(generalSettingsNotifierProvider.notifier)
                              .setEnablePredictiveBack(value),
                        _ => null,
                      },
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(8.0),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  t.aria.tabSwitching,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.misskey.enableHorizontalSwipe),
                  value: settings.enableHorizontalSwipe,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setEnableHorizontalSwipe(value),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(8.0),
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.springStiffness),
                  subtitle: Slider(
                    value: sqrtStiffness.value,
                    max: sqrt(maxTimelinesPageSpringStiffness),
                    label: pow(sqrtStiffness.value, 2).toStringAsFixed(1),
                    onChanged: settings.enableHorizontalSwipe
                        ? (value) => sqrtStiffness.value = value
                        : null,
                    onChangeEnd: (value) => ref
                        .read(generalSettingsNotifierProvider.notifier)
                        .setTimelinesPageSpringStiffness(
                          pow(value, 2).toDouble(),
                        ),
                  ),
                  trailing: IconButton(
                    tooltip: t.misskey.reset,
                    onPressed: settings.enableHorizontalSwipe
                        ? () {
                            sqrtStiffness.value = sqrt(
                              defaultTimelinesPageSpringStiffness,
                            );
                            ref
                                .read(generalSettingsNotifierProvider.notifier)
                                .setTimelinesPageSpringStiffness(
                                  defaultTimelinesPageSpringStiffness,
                                );
                          }
                        : null,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.aria.swipeSensitivity),
                  subtitle: Slider(
                    value: sensitivity.value,
                    max: _minFlingFactorToSensitivity(0.0),
                    label: sqrt(sensitivity.value).toStringAsFixed(1),
                    onChanged: settings.enableHorizontalSwipe
                        ? (value) => sensitivity.value = value
                        : null,
                    onChangeEnd: (value) => ref
                        .read(generalSettingsNotifierProvider.notifier)
                        .setTimelinesPageMinFlingFactor(
                          _sensitivityToMinFlingFactor(value),
                        ),
                  ),
                  trailing: IconButton(
                    tooltip: t.misskey.reset,
                    onPressed: settings.enableHorizontalSwipe
                        ? () {
                            sensitivity.value = _minFlingFactorToSensitivity(
                              defaultTimelinesPageMinFlingFactor,
                            );
                            ref
                                .read(generalSettingsNotifierProvider.notifier)
                                .setTimelinesPageMinFlingFactor(
                                  defaultTimelinesPageMinFlingFactor,
                                );
                          }
                        : null,
                    icon: const Icon(Icons.refresh),
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(8.0),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  t.aria.timelineHide,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.0),
                  child: Column(
                    children: [
                      ColoredBox(
                        color: Theme.of(context).colorScheme.surface,
                        child: OverflowBar(
                          alignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            TextButton(
                              onPressed: () => ref
                                  .read(
                                    generalSettingsNotifierProvider.notifier,
                                  )
                                  .setAllTimelineHidden(true),
                              child: Text(t.misskey.enableAll),
                            ),
                            TextButton(
                              onPressed: () => ref
                                  .read(
                                    generalSettingsNotifierProvider.notifier,
                                  )
                                  .setAllTimelineHidden(false),
                              child: Text(t.misskey.disableAll),
                            ),
                          ],
                        ),
                      ),
                      for (final item in hiddenTimelineSettings)
                        SwitchListTile(
                          title: Text(item.label),
                          subtitle: Text(item.description),
                          value: item.value,
                          onChanged: item.onChanged,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  t.aria.vibration,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: SwitchListTile(
                  title: Text(t.aria.enableHapticFeedback),
                  value: settings.enableHapticFeedback,
                  onChanged: (value) => ref
                      .read(generalSettingsNotifierProvider.notifier)
                      .setEnableHapticFeedback(value),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Text(
                  t.aria.cache,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8.0),
                width: maxContentWidth,
                child: ListTile(
                  title: Text(t.misskey.clearCache),
                  subtitle: Text(switch (cacheSize) {
                    AsyncValue(value: final cacheSize?) => prettyBytes(
                      cacheSize,
                    ),
                    AsyncValue(error: _?) => t.misskey.unknown,
                    _ => t.aria.calculating,
                  }),
                  trailing: const Icon(Icons.navigate_next),
                  enabled: cacheSize.value != 0,
                  onTap: () => futureWithDialog(
                    context,
                    Future(() async {
                      await ref.read(cacheManagerProvider).emptyCache();
                      final cacheDir = await getApplicationCacheDirectory();
                      await Future.wait(
                        cacheDir.listSync().map(
                          (e) => e.delete(recursive: true),
                        ),
                      );
                      ref.invalidate(cacheSizeProvider);
                      final isar = await ref.read(isarProvider.future);
                      await isar.writeTxn(
                        () => isar.riverpodStorageItems.clear(),
                      );
                    }),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
          ],
        ),
      ),
      selectedDestination: GeneralSettingsDestination.behavior,
    );
  }
}
