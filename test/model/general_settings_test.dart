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
}
