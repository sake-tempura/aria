import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../i18n/strings.g.dart';
import '../model/general_settings.dart';
import '../model/sound_settings.dart';
import '../util/note_footer_actions.dart';
import '../util/post_form_actions.dart';
import 'shared_preferences_provider.dart';

part 'general_settings_notifier_provider.g.dart';

@Riverpod(keepAlive: true)
class GeneralSettingsNotifier extends _$GeneralSettingsNotifier {
  @override
  GeneralSettings build() {
    final value = ref.watch(sharedPreferencesProvider).getString(_key);
    if (value != null) {
      return GeneralSettings.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
    } else {
      return const GeneralSettings();
    }
  }

  static const _key = 'generalSettings';

  Future<void> _save() async {
    await ref
        .read(sharedPreferencesProvider)
        .setString(_key, jsonEncode(state.toJson()));
  }

  Future<void> import(GeneralSettings generalSettings) async {
    state = generalSettings.copyWith(
      viewedRenotes: state.viewedRenotes,
      fxTwitterEmbedWarningConfirmedProvider:
          state.fxTwitterEmbedWarningConfirmedProvider,
    );
    await _save();
  }

  Future<void> setLocale(AppLocale? locale) async {
    state = state.copyWith(locale: locale);
    await _save();
  }

  Future<void> setCollapseRenotes(bool collapseRenotes) async {
    state = state.copyWith(collapseRenotes: collapseRenotes);
    await _save();
  }

  Future<void> setEnableViewedRenotes(bool enableViewedRenotes) async {
    state = state.copyWith(enableViewedRenotes: enableViewedRenotes);
    await _save();
  }

  Future<void> addViewedRenote(String noteId) async {
    if (!state.enableViewedRenotes) return;
    final current = state.viewedRenotes;
    if (current.isNotEmpty && current.last == noteId) return;
    final next = [...current.where((id) => id != noteId), noteId];
    if (next.length > 1000) {
      next.removeRange(0, next.length - 1000);
    }
    state = state.copyWith(viewedRenotes: next);
    await _save();
  }

  Future<void> clearViewedRenotes() async {
    if (state.viewedRenotes.isEmpty) return;
    state = state.copyWith(viewedRenotes: const []);
    await _save();
  }

  Future<void> setSensitive(SensitiveMediaDisplay sensitive) async {
    state = state.copyWith(sensitive: sensitive);
    await _save();
  }

  Future<void> setHighlightSensitiveMedia(bool highlightSensitiveMedia) async {
    state = state.copyWith(highlightSensitiveMedia: highlightSensitiveMedia);
    await _save();
  }

  Future<void> setAnimatedMfm(bool animatedMfm) async {
    state = state.copyWith(animatedMfm: animatedMfm);
    await _save();
  }

  Future<void> setAdvancedMfm(bool advancedMfm) async {
    state = state.copyWith(advancedMfm: advancedMfm);
    await _save();
  }

  Future<void> setDisableNoteNyaize(bool disableNoteNyaize) async {
    state = state.copyWith(disableNoteNyaize: disableNoteNyaize);
    await _save();
  }

  Future<void> setShowRepliesCount(bool showRepliesCount) async {
    state = state.copyWith(showRepliesCount: showRepliesCount);
    await _save();
  }

  Future<void> setShowRenotesCount(bool showRenotesCount) async {
    state = state.copyWith(showRenotesCount: showRenotesCount);
    await _save();
  }

  Future<void> setShowReactionsCount(bool showReactionsCount) async {
    state = state.copyWith(showReactionsCount: showReactionsCount);
    await _save();
  }

  Future<void> setShowReactionsCountInReactionButton(
    bool showReactionsCountInReactionButton,
  ) async {
    state = state.copyWith(
      showReactionsCountInReactionButton: showReactionsCountInReactionButton,
    );
    await _save();
  }

  Future<void> setHideReactionUsers(bool hideReactionUsers) async {
    state = state.copyWith(hideReactionUsers: hideReactionUsers);
    await _save();
  }

  Future<void> setHideReactionCount(HideReactionCount hideReactionCount) async {
    state = state.copyWith(hideReactionCount: hideReactionCount);
    await _save();
  }

  Future<void> setReactionChecksMuting(bool reactionChecksMuting) async {
    state = state.copyWith(reactionChecksMuting: reactionChecksMuting);
    await _save();
  }

  Future<void> setShowGapBetweenNotesInTimeline(
    bool showGapBetweenNotesInTimeline,
  ) async {
    state = state.copyWith(
      showGapBetweenNotesInTimeline: showGapBetweenNotesInTimeline,
    );
    await _save();
  }

  Future<void> setLoadRawImages(bool loadRawImages) async {
    state = state.copyWith(loadRawImages: loadRawImages);
    await _save();
  }

  Future<void> setInstanceTicker(InstanceTicker instanceTicker) async {
    state = state.copyWith(instanceTicker: instanceTicker);
    await _save();
  }

  Future<void> setShowInstanceTickerSoftwareName(
    bool showInstanceTickerSoftwareName,
  ) async {
    state = state.copyWith(
      showInstanceTickerSoftwareName: showInstanceTickerSoftwareName,
    );
    await _save();
  }

  Future<void> setShowInstanceTickerVersion(
    bool showInstanceTickerVersion,
  ) async {
    state = state.copyWith(
      showInstanceTickerVersion: showInstanceTickerVersion,
    );
    await _save();
  }

  Future<void> setShowNoteCreatedAt(bool showNoteCreatedAt) async {
    state = state.copyWith(showNoteCreatedAt: showNoteCreatedAt);
    await _save();
  }

  Future<void> setShowAvatarsInNote(bool showAvatarsInNote) async {
    state = state.copyWith(showAvatarsInNote: showAvatarsInNote);
    await _save();
  }

  Future<void> setShowAvatarsInSubNote(bool showAvatarsInSubNote) async {
    state = state.copyWith(showAvatarsInSubNote: showAvatarsInSubNote);
    await _save();
  }

  Future<void> setSquareAvatars(bool squareAvatars) async {
    state = state.copyWith(squareAvatars: squareAvatars);
    await _save();
  }

  Future<void> setShowAvatarDecorations(bool showAvatarDecorations) async {
    state = state.copyWith(showAvatarDecorations: showAvatarDecorations);
    await _save();
  }

  Future<void> setShowQuoteButtonInNoteFooter(
    bool showQuoteButtonInNoteFooter,
  ) async {
    state = state.copyWith(
      showQuoteButtonInNoteFooter: showQuoteButtonInNoteFooter,
    );
    await _save();
  }

  Future<void> setDirectRenote(bool directRenote) async {
    state = state.copyWith(directRenote: directRenote);
    await _save();
  }

  Future<void> setShowLikeButtonInNoteFooter(
    bool showLikeButtonInNoteFooter,
  ) async {
    state = state.copyWith(
      showLikeButtonInNoteFooter: showLikeButtonInNoteFooter,
    );
    await _save();
  }

  Future<void> setShowClipButtonInNoteFooter(
    bool showClipButtonInNoteFooter,
  ) async {
    state = state.copyWith(
      showClipButtonInNoteFooter: showClipButtonInNoteFooter,
    );
    await _save();
  }

  Future<void> setShowTranslateButtonInNoteFooter(
    bool showTranslateButtonInNoteFooter,
  ) async {
    state = state.copyWith(
      showTranslateButtonInNoteFooter: showTranslateButtonInNoteFooter,
    );
    await _save();
  }

  Future<void> setNoteFooterActionsWithLegacy(
    List<NoteFooterAction> actions, {
    bool resetLegacyVisibility = false,
  }) async {
    const defaults = GeneralSettings();
    final before = getConfigurableNoteFooterActions(state);
    final normalized = normalizeNoteFooterActions(
      actions.map((action) => action.name),
    );
    bool syncLegacyVisibility(bool current, NoteFooterAction action) {
      if (!before.contains(action) && normalized.contains(action)) {
        return true;
      }
      if (before.contains(action) && !normalized.contains(action)) {
        return false;
      }
      return current;
    }

    state = state.copyWith(
      noteFooterActions: normalized.map((action) => action.name).toList(),
      showQuoteButtonInNoteFooter: resetLegacyVisibility
          ? defaults.showQuoteButtonInNoteFooter
          : syncLegacyVisibility(
              state.showQuoteButtonInNoteFooter,
              NoteFooterAction.quote,
            ),
      showClipButtonInNoteFooter: resetLegacyVisibility
          ? defaults.showClipButtonInNoteFooter
          : syncLegacyVisibility(
              state.showClipButtonInNoteFooter,
              NoteFooterAction.clip,
            ),
      showTranslateButtonInNoteFooter: resetLegacyVisibility
          ? defaults.showTranslateButtonInNoteFooter
          : syncLegacyVisibility(
              state.showTranslateButtonInNoteFooter,
              NoteFooterAction.translate,
            ),
    );
    await _save();
  }

  Future<void> setShowNoteReactionsViewer(bool showNoteReactionsViewer) async {
    state = state.copyWith(showNoteReactionsViewer: showNoteReactionsViewer);
    await _save();
  }

  Future<void> setShowSubNoteReactionsViewer(
    bool showSubNoteReactionsViewer,
  ) async {
    state = state.copyWith(
      showSubNoteReactionsViewer: showSubNoteReactionsViewer,
    );
    await _save();
  }

  Future<void> setShowNoteFooter(bool showNoteFooter) async {
    state = state.copyWith(showNoteFooter: showNoteFooter);
    await _save();
  }

  Future<void> setShowSubNoteFooter(bool showSubNoteFooter) async {
    state = state.copyWith(showSubNoteFooter: showSubNoteFooter);
    await _save();
  }

  Future<void> setAlwaysExpandCw(bool alwaysExpandCw) async {
    state = state.copyWith(alwaysExpandCw: alwaysExpandCw);
    await _save();
  }

  Future<void> setAlwaysExpandLongNote(bool alwaysExpandLongNote) async {
    state = state.copyWith(alwaysExpandLongNote: alwaysExpandLongNote);
    await _save();
  }

  Future<void> setAlwaysExpandMediaInSubNote(
    bool alwaysExpandMediaInSubNote,
  ) async {
    state = state.copyWith(
      alwaysExpandMediaInSubNote: alwaysExpandMediaInSubNote,
    );
    await _save();
  }

  Future<void> setMergeReactionsByName(bool mergeReactionsByName) async {
    state = state.copyWith(mergeReactionsByName: mergeReactionsByName);
    await _save();
  }

  Future<void> setAlwaysShowAllReactions(bool alwaysShowAllReactions) async {
    state = state.copyWith(alwaysShowAllReactions: alwaysShowAllReactions);
    await _save();
  }

  Future<void> setShowSoftWordMutedWord(bool showSoftWordMutedWord) async {
    state = state.copyWith(showSoftWordMutedWord: showSoftWordMutedWord);
    await _save();
  }

  Future<void> setNicknameEnabled(bool nicknameEnabled) async {
    state = state.copyWith(nicknameEnabled: nicknameEnabled);
    await _save();
  }

  Future<void> setUserNickname(String key, String? nickname) async {
    final nicknameMap = Map<String, String>.of(state.nicknameMap);
    if (nickname == null || nickname.isEmpty) {
      nicknameMap.remove(key);
    } else {
      nicknameMap[key] = nickname;
    }
    state = state.copyWith(nicknameMap: nicknameMap);
    await _save();
  }

  Future<void> setAnonymizeMutedUsers(bool anonymizeMutedUsers) async {
    state = state.copyWith(anonymizeMutedUsers: anonymizeMutedUsers);
    await _save();
  }

  Future<void> setListenbrainzNoteFormat(String listenbrainzNoteFormat) async {
    state = state.copyWith(listenbrainzNoteFormat: listenbrainzNoteFormat);
    await _save();
  }

  Future<void> setListenbrainzNoteVisibility(
    String listenbrainzNoteVisibility,
  ) async {
    state = state.copyWith(
      listenbrainzNoteVisibility: listenbrainzNoteVisibility,
    );
    await _save();
  }

  Future<void> setListenbrainzRefreshIntervalSec(
    int listenbrainzRefreshIntervalSec,
  ) async {
    state = state.copyWith(
      listenbrainzRefreshIntervalSec: listenbrainzRefreshIntervalSec,
    );
    await _save();
  }

  Future<void> setMediaListWithOneImageAppearance(
    MediaListWithOneImageAppearance? mediaListWithOneImageAppearance,
  ) async {
    state = state.copyWith(
      mediaListWithOneImageAppearance: mediaListWithOneImageAppearance,
    );
    await _save();
  }

  Future<void> setThumbnailBoxFit(BoxFit thumbnailBoxFit) async {
    state = state.copyWith(thumbnailBoxFit: thumbnailBoxFit);
    await _save();
  }

  Future<void> setFontFamily(String? fontFamily) async {
    state = state.copyWith(fontFamily: fontFamily);
    await _save();
  }

  Future<void> setSerifFontFamily(String? serifFontFamily) async {
    state = state.copyWith(serifFontFamily: serifFontFamily);
    await _save();
  }

  Future<void> setMonospaceFontFamily(String? monospaceFontFamily) async {
    state = state.copyWith(monospaceFontFamily: monospaceFontFamily);
    await _save();
  }

  Future<void> setCursiveFontFamily(String? cursiveFontFamily) async {
    state = state.copyWith(cursiveFontFamily: cursiveFontFamily);
    await _save();
  }

  Future<void> setFantasyFontFamily(String? fantasyFontFamily) async {
    state = state.copyWith(fantasyFontFamily: fantasyFontFamily);
    await _save();
  }

  Future<void> setEmojiFontFamily(String? emojiFontFamily) async {
    state = state.copyWith(emojiFontFamily: emojiFontFamily);
    await _save();
  }

  Future<void> setMathFontFamily(String? mathFontFamily) async {
    state = state.copyWith(mathFontFamily: mathFontFamily);
    await _save();
  }

  Future<void> setEmojiStyle(EmojiStyle emojiStyle) async {
    state = state.copyWith(emojiStyle: emojiStyle);
    await _save();
  }

  Future<void> setFontSize(double fontSize) async {
    state = state.copyWith(fontSize: fontSize);
    await _save();
  }

  Future<void> setLineHeight(double lineHeight) async {
    state = state.copyWith(lineHeight: lineHeight);
    await _save();
  }

  Future<void> setAvatarScale(double avatarScale) async {
    state = state.copyWith(avatarScale: avatarScale);
    await _save();
  }

  Future<void> setReactionsDisplayScale(double reactionsDisplayScale) async {
    state = state.copyWith(reactionsDisplayScale: reactionsDisplayScale);
    await _save();
  }

  Future<void> setLimitWidthOfReaction(bool limitWidthOfReaction) async {
    state = state.copyWith(limitWidthOfReaction: limitWidthOfReaction);
    await _save();
  }

  Future<void> setNoteFooterScale(double noteFooterScale) async {
    state = state.copyWith(noteFooterScale: noteFooterScale);
    await _save();
  }

  Future<void> setNoteVerticalPadding(double noteVerticalPadding) async {
    state = state.copyWith(noteVerticalPadding: noteVerticalPadding);
    await _save();
  }

  Future<void> setNoteHorizontalPadding(double noteHorizontalPadding) async {
    state = state.copyWith(noteHorizontalPadding: noteHorizontalPadding);
    await _save();
  }

  Future<void> setPublicNoteBackgroundColor(
    Color? publicNoteBackgroundColor,
  ) async {
    state = state.copyWith(
      publicNoteBackgroundColor: publicNoteBackgroundColor,
    );
    await _save();
  }

  Future<void> setHomeNoteBackgroundColor(
    Color? homeNoteBackgroundColor,
  ) async {
    state = state.copyWith(homeNoteBackgroundColor: homeNoteBackgroundColor);
    await _save();
  }

  Future<void> setFollowersNoteBackgroundColor(
    Color? followersNoteBackgroundColor,
  ) async {
    state = state.copyWith(
      followersNoteBackgroundColor: followersNoteBackgroundColor,
    );
    await _save();
  }

  Future<void> setSpecifiedNoteBackgroundColor(
    Color? specifiedNoteBackgroundColor,
  ) async {
    state = state.copyWith(
      specifiedNoteBackgroundColor: specifiedNoteBackgroundColor,
    );
    await _save();
  }

  Future<void> setUseNoteVisibilityColoring(
    bool useNoteVisibilityColoring,
  ) async {
    state = state.copyWith(
      useNoteVisibilityColoring: useNoteVisibilityColoring,
    );
    await _save();
  }

  Future<void> setNoteVisibilityColorPublicNonLtl(Color color) async {
    state = state.copyWith(noteVisibilityColorPublicNonLtl: color);
    await _save();
  }

  Future<void> setNoteVisibilityColorHome(Color color) async {
    state = state.copyWith(noteVisibilityColorHome: color);
    await _save();
  }

  Future<void> setNoteVisibilityColorFollowers(Color color) async {
    state = state.copyWith(noteVisibilityColorFollowers: color);
    await _save();
  }

  Future<void> setNoteVisibilityColorSpecified(Color color) async {
    state = state.copyWith(noteVisibilityColorSpecified: color);
    await _save();
  }

  Future<void> setNoteVisibilityColorLocalOnly(Color color) async {
    state = state.copyWith(noteVisibilityColorLocalOnly: color);
    await _save();
  }

  Future<void> setEmojiPickerUseDialog(bool emojiPickerUseDialog) async {
    state = state.copyWith(emojiPickerUseDialog: emojiPickerUseDialog);
    await _save();
  }

  Future<void> setEmojiPickerScale(double emojiPickerScale) async {
    state = state.copyWith(emojiPickerScale: emojiPickerScale);
    await _save();
  }

  Future<void> setEmojiPickerAutofocus(bool emojiPickerAutofocus) async {
    state = state.copyWith(emojiPickerAutofocus: emojiPickerAutofocus);
    await _save();
  }

  Future<void> setEmojiPickerKeepOpen(bool emojiPickerKeepOpen) async {
    state = state.copyWith(emojiPickerKeepOpen: emojiPickerKeepOpen);
    await _save();
  }

  Future<void> setDataSaverMedia(bool dataSaverMedia) async {
    state = state.copyWith(dataSaverMedia: dataSaverMedia);
    await _save();
  }

  Future<void> setDataSaverAvatar(bool dataSaverAvatar) async {
    state = state.copyWith(dataSaverAvatar: dataSaverAvatar);
    await _save();
  }

  Future<void> setDataSaverUrlPreview(bool dataSaverUrlPreview) async {
    state = state.copyWith(dataSaverUrlPreview: dataSaverUrlPreview);
    await _save();
  }

  Future<void> setDisableDataSaverWhenOnWifi(
    bool disableDataSaverWhenOnWifi,
  ) async {
    state = state.copyWith(
      disableDataSaverWhenOnWifi: disableDataSaverWhenOnWifi,
    );
    await _save();
  }

  Future<void> setReduceAnimation(bool reduceAnimation) async {
    state = state.copyWith(reduceAnimation: reduceAnimation);
    await _save();
  }

  Future<void> setDisableShowingAnimatedImages(
    bool disableShowingAnimatedImages,
  ) async {
    state = state.copyWith(
      disableShowingAnimatedImages: disableShowingAnimatedImages,
    );
    await _save();
  }

  Future<void> setEnableEmojiFadeIn(bool enableEmojiFadeIn) async {
    state = state.copyWith(enableEmojiFadeIn: enableEmojiFadeIn);
    await _save();
  }

  Future<void> setForceShowAds(bool forceShowAds) async {
    state = state.copyWith(forceShowAds: forceShowAds);
    await _save();
  }

  Future<void> setUseGroupedNotifications(bool useGroupedNotifications) async {
    state = state.copyWith(useGroupedNotifications: useGroupedNotifications);
    await _save();
  }

  Future<void> setShowOnlineStatus(bool showOnlineStatus) async {
    state = state.copyWith(showOnlineStatus: showOnlineStatus);
    await _save();
  }

  Future<void> setShowTimelineTabBarAtBottom(
    bool showTimelineTabBarAtBottom,
  ) async {
    state = state.copyWith(
      showTimelineTabBarAtBottom: showTimelineTabBarAtBottom,
    );
    await _save();
  }

  Future<void> setShowMenuButtonInTabBar(bool showMenuButtonInTabBar) async {
    state = state.copyWith(showMenuButtonInTabBar: showMenuButtonInTabBar);
    await _save();
  }

  Future<void> setShowTabHeaderInOneLine(bool showTabHeaderInOneLine) async {
    state = state.copyWith(showTabHeaderInOneLine: showTabHeaderInOneLine);
    await _save();
  }

  Future<void> setAlwaysShowTabHeader(bool alwaysShowTabHeader) async {
    state = state.copyWith(alwaysShowTabHeader: alwaysShowTabHeader);
    await _save();
  }

  Future<void> setShowTimelineLastViewedAt(
    bool showTimelineLastViewedAt,
  ) async {
    state = state.copyWith(showTimelineLastViewedAt: showTimelineLastViewedAt);
    await _save();
  }

  Future<void> setShowPopupOnNewNote(bool showPopupOnNewNote) async {
    state = state.copyWith(showPopupOnNewNote: showPopupOnNewNote);
    await _save();
  }

  Future<void> setHideLocalTimeLine(bool hideLocalTimeLine) async {
    state = state.copyWith(hideLocalTimeLine: hideLocalTimeLine);
    await _save();
  }

  Future<void> setHideSocialTimeLine(bool hideSocialTimeLine) async {
    state = state.copyWith(hideSocialTimeLine: hideSocialTimeLine);
    await _save();
  }

  Future<void> setHideGlobalTimeLine(bool hideGlobalTimeLine) async {
    state = state.copyWith(hideGlobalTimeLine: hideGlobalTimeLine);
    await _save();
  }

  Future<void> setHideLists(bool hideLists) async {
    state = state.copyWith(hideLists: hideLists);
    await _save();
  }

  Future<void> setHideAntennas(bool hideAntennas) async {
    state = state.copyWith(hideAntennas: hideAntennas);
    await _save();
  }

  Future<void> setHideChannel(bool hideChannel) async {
    state = state.copyWith(hideChannel: hideChannel);
    await _save();
  }

  Future<void> setAllTimelineHidden(bool hidden) async {
    state = state.copyWith(
      hideLocalTimeLine: hidden,
      hideSocialTimeLine: hidden,
      hideGlobalTimeLine: hidden,
      hideLists: hidden,
      hideAntennas: hidden,
      hideChannel: hidden,
    );
    await _save();
  }

  Future<void> setTimelinesPageButtonTypes(
    List<TimelinesPageButtonType?> timelinesPageButtonTypes,
  ) async {
    state = state.copyWith(timelinesPageButtonTypes: timelinesPageButtonTypes);
    await _save();
  }

  Future<void> setShowSmallTimelinesPageButtons(
    bool showSmallTimelinesPageButtons,
  ) async {
    state = state.copyWith(
      showSmallTimelinesPageButtons: showSmallTimelinesPageButtons,
    );
    await _save();
  }

  Future<void> setShowSquaredTimelinesPageButtons(
    bool showSquaredTimelinesPageButtons,
  ) async {
    state = state.copyWith(
      showSquaredTimelinesPageButtons: showSquaredTimelinesPageButtons,
    );
    await _save();
  }

  Future<void> setShowCharacterCount(bool showCharacterCount) async {
    state = state.copyWith(showCharacterCount: showCharacterCount);
    await _save();
  }

  Future<void> setEnableSpellCheck(bool enableSpellCheck) async {
    state = state.copyWith(enableSpellCheck: enableSpellCheck);
    await _save();
  }

  Future<void> setShowImageInNotification(bool showImageInNotification) async {
    state = state.copyWith(showImageInNotification: showImageInNotification);
    await _save();
  }

  Future<void> setShowEmojiInReactionNotification(
    bool showEmojiInReactionNotification,
  ) async {
    state = state.copyWith(
      showEmojiInReactionNotification: showEmojiInReactionNotification,
    );
    await _save();
  }

  Future<void> setEnableInfiniteScroll(bool enableInfiniteScroll) async {
    state = state.copyWith(enableInfiniteScroll: enableInfiniteScroll);
    await _save();
  }

  Future<void> setKeepScreenOn(bool keepScreenOn) async {
    state = state.copyWith(keepScreenOn: keepScreenOn);
    await _save();
  }

  Future<void> setOpenSensitiveMediaOnDoubleTap(
    bool openSensitiveMediaOnDoubleTap,
  ) async {
    state = state.copyWith(
      openSensitiveMediaOnDoubleTap: openSensitiveMediaOnDoubleTap,
    );
    await _save();
  }

  Future<void> setNoteTapAction(NoteActionType noteTapAction) async {
    state = state.copyWith(noteTapAction: noteTapAction);
    await _save();
  }

  Future<void> setNoteLongPressAction(
    NoteActionType noteLongPressAction,
  ) async {
    state = state.copyWith(noteLongPressAction: noteLongPressAction);
    await _save();
  }

  Future<void> setNoteDoubleTapAction(
    NoteActionType noteDoubleTapAction,
  ) async {
    state = state.copyWith(noteDoubleTapAction: noteDoubleTapAction);
    await _save();
  }

  Future<void> setConfirmBeforePost(bool confirmBeforePost) async {
    state = state.copyWith(confirmBeforePost: confirmBeforePost);
    await _save();
  }

  Future<void> setConfirmBeforeRenote(bool confirmBeforeRenote) async {
    state = state.copyWith(confirmBeforeRenote: confirmBeforeRenote);
    await _save();
  }

  Future<void> setConfirmBeforeReact(bool confirmBeforeReact) async {
    state = state.copyWith(confirmBeforeReact: confirmBeforeReact);
    await _save();
  }

  Future<void> setConfirmBeforeLike(bool confirmBeforeLike) async {
    state = state.copyWith(confirmBeforeLike: confirmBeforeLike);
    await _save();
  }

  Future<void> setConfirmBeforeFollow(bool confirmBeforeFollow) async {
    state = state.copyWith(confirmBeforeFollow: confirmBeforeFollow);
    await _save();
  }

  Future<void> setConfirmBeforePostingMediaWithoutComment(
    bool confirmBeforePostingMediaWithoutComment,
  ) async {
    state = state.copyWith(
      confirmBeforePostingMediaWithoutComment:
          confirmBeforePostingMediaWithoutComment,
    );
    await _save();
  }

  Future<void> setConfirmWhenRevealingSensitiveMedia(
    bool confirmWhenRevealingSensitiveMedia,
  ) async {
    state = state.copyWith(
      confirmWhenRevealingSensitiveMedia: confirmWhenRevealingSensitiveMedia,
    );
    await _save();
  }

  Future<void> setHidePostFormAfterPost(bool hidePostFormAfterPost) async {
    state = state.copyWith(hidePostFormAfterPost: hidePostFormAfterPost);
    await _save();
  }

  Future<void> setLaunchMode(LaunchMode launchMode) async {
    state = state.copyWith(launchMode: launchMode);
    await _save();
  }

  Future<void> setMediaSaveLocation(String? mediaSaveLocation) async {
    state = state.copyWith(mediaSaveLocation: mediaSaveLocation);
    await _save();
  }

  Future<void> setEnablePredictiveBack(bool enablePredictiveBack) async {
    state = state.copyWith(enablePredictiveBack: enablePredictiveBack);
    await _save();
  }

  Future<void> setEnableHorizontalSwipe(bool enableHorizontalSwipe) async {
    state = state.copyWith(enableHorizontalSwipe: enableHorizontalSwipe);
    await _save();
  }

  Future<void> setTimelinesPageSpringStiffness(
    double timelinesPageSpringStiffness,
  ) async {
    state = state.copyWith(
      timelinesPageSpringStiffness: timelinesPageSpringStiffness,
    );
    await _save();
  }

  Future<void> setTimelinesPageMinFlingFactor(
    double timelinesPageMinFlingFactor,
  ) async {
    state = state.copyWith(
      timelinesPageMinFlingFactor: timelinesPageMinFlingFactor,
    );
    await _save();
  }

  Future<void> setEnableHapticFeedback(bool enableHapticFeedback) async {
    state = state.copyWith(enableHapticFeedback: enableHapticFeedback);
    await _save();
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    state = state.copyWith(themeMode: themeMode);
    await _save();
  }

  Future<void> setLightThemeId(String lightThemeId) async {
    state = state.copyWith(lightThemeId: lightThemeId);
    await _save();
  }

  Future<void> setDarkThemeId(String darkThemeId) async {
    state = state.copyWith(darkThemeId: darkThemeId);
    await _save();
  }

  Future<void> setSound(SoundSettings sound) async {
    state = state.copyWith(sound: sound);
    await _save();
  }

  Future<void> setSearchUsersByUsername(bool searchUsersByUsername) async {
    state = state.copyWith(searchUsersByUsername: searchUsersByUsername);
    await _save();
  }

  Future<void> setClientMediaProxyUrl(String clientMediaProxyUrl) async {
    state = state.copyWith(clientMediaProxyUrl: clientMediaProxyUrl);
    await _save();
  }

  Future<void> setEnableFxTwitterEmbed(bool enableFxTwitterEmbed) async {
    state = state.copyWith(enableFxTwitterEmbed: enableFxTwitterEmbed);
    await _save();
  }

  Future<void> setDefaultFxTwitterEmbedProvider(String provider) async {
    state = state.copyWith(defaultFxTwitterEmbedProvider: provider);
    await _save();
  }

  Future<void> setFxTwitterEmbedWarningConfirmedProvider(
    String? provider,
  ) async {
    state = state.copyWith(fxTwitterEmbedWarningConfirmedProvider: provider);
    await _save();
  }

  Future<void> setPostFormActions(List<PostFormAction> actions) async {
    state = state.copyWith(
      postFormActions: normalizePostFormActions(
        actions.map((action) => action.name),
      ).map((action) => action.name).toList(),
    );
    await _save();
  }

  Future<void> setUseTextAreaAutoSize(bool useTextAreaAutoSize) async {
    state = state.copyWith(useTextAreaAutoSize: useTextAreaAutoSize);
    await _save();
  }

  Future<void> setChooseFileFrom(ChooseFileFrom chooseFileFrom) async {
    state = state.copyWith(chooseFileFrom: chooseFileFrom);
    await _save();
  }
}
