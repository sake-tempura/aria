import 'package:material_ui/material_ui.dart';

import '../i18n/strings.g.dart';
import '../model/general_settings.dart';

List<PostFormAction> normalizePostFormActions(Iterable<String> actions) {
  final values = PostFormAction.values.asNameMap();
  final normalized = <PostFormAction>[];
  for (final action in actions) {
    final value = values[action];
    if (value != null && !normalized.contains(value)) {
      normalized.add(value);
    }
  }
  return normalized;
}

String postFormActionLabel(PostFormAction action) {
  return switch (action) {
    PostFormAction.attachFileUpload =>
      '${t.misskey.attachFile} (${t.misskey.upload})',
    PostFormAction.attachFileFromDrive =>
      '${t.misskey.attachFile} (${t.misskey.fromDrive})',
    PostFormAction.poll => t.misskey.poll,
    PostFormAction.scheduledNoteDelete => t.aria.scheduledDelete,
    PostFormAction.useCw => t.misskey.useCw,
    PostFormAction.mention => t.misskey.mention,
    PostFormAction.hashtags => t.misskey.hashtags,
    PostFormAction.addMfmFunction => t.misskey.addMfmFunction,
    PostFormAction.clearPost => t.aria.clearPost,
    PostFormAction.notesTransformation => t.aria.llmImproveDraft,
    PostFormAction.postReview => t.aria.llmReviewDraft,
    PostFormAction.deliveryTargets => t.aria.deliveryTargets,
    PostFormAction.emoji => t.misskey.emoji,
    PostFormAction.channel => t.misskey.channel,
    PostFormAction.schedulePost => t.misskey.schedulePost,
  };
}

IconData postFormActionIcon(PostFormAction action) {
  return switch (action) {
    PostFormAction.attachFileUpload => Icons.add_photo_alternate,
    PostFormAction.attachFileFromDrive => Icons.cloud_download,
    PostFormAction.poll => Icons.bar_chart,
    PostFormAction.scheduledNoteDelete => Icons.auto_delete,
    PostFormAction.useCw => Icons.visibility_off,
    PostFormAction.mention => Icons.alternate_email,
    PostFormAction.hashtags => Icons.tag,
    PostFormAction.addMfmFunction => Icons.palette,
    PostFormAction.clearPost => Icons.delete,
    PostFormAction.notesTransformation => Icons.auto_fix_high,
    PostFormAction.postReview => Icons.rate_review,
    PostFormAction.deliveryTargets => Icons.dns,
    PostFormAction.emoji => Icons.mood,
    PostFormAction.channel => Icons.tv,
    PostFormAction.schedulePost => Icons.schedule,
  };
}
