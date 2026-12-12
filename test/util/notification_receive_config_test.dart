import 'package:aria/util/notification_receive_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  test('sets and reads notification receive configs', () {
    const configs = NotificationRecieveConfigs();
    final updated = setNotificationReceiveConfigValue(
      configs,
      'reaction',
      const NotificationRecieveConfig(type: 'followingOrFollower'),
    );

    expect(
      notificationReceiveConfigFor(updated, 'reaction')?.type,
      'followingOrFollower',
    );
    expect(notificationReceiveConfigFor(updated, 'follow'), isNull);
  });

  test('sets Tempura-only notification receive configs', () {
    const configs = NotificationRecieveConfigs();
    final updated = setNotificationReceiveConfigValue(
      configs,
      'llmModerationQueue',
      const NotificationRecieveConfig(type: 'never'),
    );
    final jobUpdated = setNotificationReceiveConfigValue(
      updated,
      'llmJobCompleted',
      const NotificationRecieveConfig(type: 'never'),
    );

    expect(jobUpdated.llmModerationQueue?.type, 'never');
    expect(jobUpdated.llmJobCompleted?.type, 'never');
    expect(
      notificationReceiveConfigFor(jobUpdated, 'llmJobCompleted')?.type,
      'never',
    );
    expect(configurableNotificationReceiveTypes, contains('llmJobCompleted'));
  });

  test('preserves additional configs while updating a known type', () {
    const configs = NotificationRecieveConfigs(
      additionalConfigs: {
        'futureNotificationType': {'type': 'never'},
      },
    );
    final updated = setNotificationReceiveConfigValue(
      configs,
      'follow',
      const NotificationRecieveConfig(type: 'list', userListId: 'list1'),
    );

    expect(updated.additionalConfigs['futureNotificationType'], {
      'type': 'never',
    });
    expect(updated.toJson()['futureNotificationType'], {'type': 'never'});
    expect(updated.follow?.userListId, 'list1');
  });

  test('on/off-only types match Tempura notification settings', () {
    expect(onOffNotificationReceiveTypes, contains('llmModerationQueue'));
    expect(onOffNotificationReceiveTypes, contains('llmJobCompleted'));
    expect(onOffNotificationReceiveTypes, contains('login'));
    expect(onOffNotificationReceiveTypes, contains('createToken'));
    expect(onOffNotificationReceiveTypes, isNot(contains('reaction')));
  });
}
