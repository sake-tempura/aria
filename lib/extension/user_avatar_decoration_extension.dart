import 'package:misskey_dart/misskey_dart.dart';

extension UserAvatarDecorationExtension on UserAvatarDecoration {
  bool get isBelowAvatar => showBehind ?? showBelow ?? false;
}
