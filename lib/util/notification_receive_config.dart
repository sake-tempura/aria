import 'package:misskey_dart/misskey_dart.dart';

const configurableNotificationReceiveTypes = [
  'follow',
  'unfollow',
  'mention',
  'reply',
  'renote',
  'quote',
  'reaction',
  'pollEnded',
  'scheduledNotePosted',
  'scheduledNotePostFailed',
  'receiveFollowRequest',
  'blocked',
  'unblocked',
  'app',
  'chatRoomInvitationReceived',
  'achievementEarned',
  'login',
  'createToken',
  'llmModerationQueue',
];

const onOffNotificationReceiveTypes = {
  'app',
  'achievementEarned',
  'login',
  'createToken',
  'llmModerationQueue',
  'scheduledNotePosted',
  'scheduledNotePostFailed',
};

NotificationRecieveConfig? notificationReceiveConfigFor(
  NotificationRecieveConfigs configs,
  String type,
) {
  return switch (type) {
    'note' => configs.note,
    'follow' => configs.follow,
    'unfollow' => configs.unfollow,
    'mention' => configs.mention,
    'reply' => configs.reply,
    'renote' => configs.renote,
    'quote' => configs.quote,
    'reaction' => configs.reaction,
    'pollEnded' => configs.pollEnded,
    'scheduledNotePosted' => configs.scheduledNotePosted,
    'scheduledNotePostFailed' => configs.scheduledNotePostFailed,
    'receiveFollowRequest' => configs.receiveFollowRequest,
    'followRequestAccepted' => configs.followRequestAccepted,
    'followRequestRejected' => configs.followRequestRejected,
    'blocked' => configs.blocked,
    'unblocked' => configs.unblocked,
    'loginFailed' => configs.loginFailed,
    'roleAssigned' => configs.roleAssigned,
    'chatRoomInvitationReceived' => configs.chatRoomInvitationReceived,
    'achievementEarned' => configs.achievementEarned,
    'exportCompleted' => configs.exportCompleted,
    'app' => configs.app,
    'test' => configs.test,
    'login' => configs.login,
    'createToken' => configs.createToken,
    'llmModerationQueue' => configs.llmModerationQueue,
    _ => null,
  };
}

NotificationRecieveConfigs setNotificationReceiveConfigValue(
  NotificationRecieveConfigs configs,
  String type,
  NotificationRecieveConfig config,
) {
  return switch (type) {
    'note' => configs.copyWith(note: config),
    'follow' => configs.copyWith(follow: config),
    'unfollow' => configs.copyWith(unfollow: config),
    'mention' => configs.copyWith(mention: config),
    'reply' => configs.copyWith(reply: config),
    'renote' => configs.copyWith(renote: config),
    'quote' => configs.copyWith(quote: config),
    'reaction' => configs.copyWith(reaction: config),
    'pollEnded' => configs.copyWith(pollEnded: config),
    'scheduledNotePosted' => configs.copyWith(scheduledNotePosted: config),
    'scheduledNotePostFailed' => configs.copyWith(
      scheduledNotePostFailed: config,
    ),
    'receiveFollowRequest' => configs.copyWith(receiveFollowRequest: config),
    'followRequestAccepted' => configs.copyWith(followRequestAccepted: config),
    'followRequestRejected' => configs.copyWith(followRequestRejected: config),
    'blocked' => configs.copyWith(blocked: config),
    'unblocked' => configs.copyWith(unblocked: config),
    'loginFailed' => configs.copyWith(loginFailed: config),
    'roleAssigned' => configs.copyWith(roleAssigned: config),
    'chatRoomInvitationReceived' => configs.copyWith(
      chatRoomInvitationReceived: config,
    ),
    'achievementEarned' => configs.copyWith(achievementEarned: config),
    'exportCompleted' => configs.copyWith(exportCompleted: config),
    'app' => configs.copyWith(app: config),
    'test' => configs.copyWith(test: config),
    'login' => configs.copyWith(login: config),
    'createToken' => configs.copyWith(createToken: config),
    'llmModerationQueue' => configs.copyWith(llmModerationQueue: config),
    _ => configs,
  };
}
