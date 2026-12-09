import 'package:aria/model/general_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hidden timeline settings default to false for old settings JSON', () {
    final settings = GeneralSettings.fromJson(const {});

    expect(settings.hideLocalTimeLine, isFalse);
    expect(settings.hideSocialTimeLine, isFalse);
    expect(settings.hideGlobalTimeLine, isFalse);
    expect(settings.hideLists, isFalse);
    expect(settings.hideAntennas, isFalse);
    expect(settings.hideChannel, isFalse);
  });

  test('hidden timeline settings round-trip through JSON', () {
    const settings = GeneralSettings(
      hideLocalTimeLine: true,
      hideSocialTimeLine: true,
      hideGlobalTimeLine: true,
      hideLists: true,
      hideAntennas: true,
      hideChannel: true,
    );

    final restored = GeneralSettings.fromJson(settings.toJson());

    expect(restored.hideLocalTimeLine, isTrue);
    expect(restored.hideSocialTimeLine, isTrue);
    expect(restored.hideGlobalTimeLine, isTrue);
    expect(restored.hideLists, isTrue);
    expect(restored.hideAntennas, isTrue);
    expect(restored.hideChannel, isTrue);
  });

  test('reaction privacy settings default and round-trip through JSON', () {
    final defaultSettings = GeneralSettings.fromJson(const {});

    expect(defaultSettings.hideReactionUsers, isFalse);
    expect(defaultSettings.hideReactionCount, HideReactionCount.none);
    expect(defaultSettings.reactionChecksMuting, isTrue);

    const settings = GeneralSettings(
      hideReactionUsers: true,
      hideReactionCount: HideReactionCount.others,
      reactionChecksMuting: false,
    );
    final restored = GeneralSettings.fromJson(settings.toJson());

    expect(restored.hideReactionUsers, isTrue);
    expect(restored.hideReactionCount, HideReactionCount.others);
    expect(restored.reactionChecksMuting, isFalse);
  });

  test('FxTwitter and post form settings round-trip through JSON', () {
    final defaultSettings = GeneralSettings.fromJson(const {});

    expect(defaultSettings.enableFxTwitterEmbed, isTrue);
    expect(defaultSettings.defaultFxTwitterEmbedProvider, 'fxtwitter.com');
    expect(defaultSettings.useTextAreaAutoSize, isFalse);
    expect(defaultSettings.chooseFileFrom, ChooseFileFrom.newDialog);

    const settings = GeneralSettings(
      enableFxTwitterEmbed: false,
      defaultFxTwitterEmbedProvider: 'fx.example.com',
      useTextAreaAutoSize: true,
      chooseFileFrom: ChooseFileFrom.oldDialog,
    );
    final restored = GeneralSettings.fromJson(settings.toJson());

    expect(restored.enableFxTwitterEmbed, isFalse);
    expect(restored.defaultFxTwitterEmbedProvider, 'fx.example.com');
    expect(restored.useTextAreaAutoSize, isTrue);
    expect(restored.chooseFileFrom, ChooseFileFrom.oldDialog);
  });

  test('note footer actions default and round-trip through JSON', () {
    final defaultSettings = GeneralSettings.fromJson(const {});

    expect(defaultSettings.noteFooterActions, defaultNoteFooterActions);

    const settings = GeneralSettings(
      noteFooterActions: ['copyLink', 'reply', 'menu'],
    );
    final restored = GeneralSettings.fromJson(settings.toJson());

    expect(restored.noteFooterActions, ['copyLink', 'reply', 'menu']);
  });

  test('user display settings default and round-trip through JSON', () {
    final defaultSettings = GeneralSettings.fromJson(const {});

    expect(defaultSettings.nicknameEnabled, isTrue);
    expect(defaultSettings.nicknameMap, isEmpty);
    expect(defaultSettings.anonymizeMutedUsers, isTrue);

    const settings = GeneralSettings(
      nicknameEnabled: false,
      nicknameMap: {'misskey.tld/user1': 'nickname'},
      anonymizeMutedUsers: false,
    );
    final restored = GeneralSettings.fromJson(settings.toJson());

    expect(restored.nicknameEnabled, isFalse);
    expect(restored.nicknameMap, {'misskey.tld/user1': 'nickname'});
    expect(restored.anonymizeMutedUsers, isFalse);
  });
}
