import 'package:aria/model/general_settings.dart';
import 'package:aria/util/post_form_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizePostFormActions removes unknown and duplicate actions', () {
    expect(
      normalizePostFormActions([
        'poll',
        'unknown',
        'useCw',
        'poll',
        'postReview',
      ]),
      [PostFormAction.poll, PostFormAction.useCw, PostFormAction.postReview],
    );
  });

  test('default post form actions preserve the Tempura action order', () {
    expect(normalizePostFormActions(defaultPostFormActions), [
      PostFormAction.attachFileUpload,
      PostFormAction.attachFileFromDrive,
      PostFormAction.poll,
      PostFormAction.scheduledNoteDelete,
      PostFormAction.useCw,
      PostFormAction.mention,
      PostFormAction.hashtags,
      PostFormAction.addMfmFunction,
      PostFormAction.postReview,
      PostFormAction.emoji,
      PostFormAction.channel,
      PostFormAction.schedulePost,
    ]);
  });
}
