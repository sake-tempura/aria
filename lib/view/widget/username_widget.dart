import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../extension/user_extension.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/general_settings_notifier_provider.dart';
import 'mfm.dart';

class const UsernameWidget({
  super.key,
  required final Account account,
  final List<InlineSpan>? leadingSpans,
  required final User user,
  final List<InlineSpan>? trailingSpans,
  final Widget Function(BuildContext context, InlineSpan span)? builder,
  final TextStyle? style,
  final TextAlign? textAlign,
  final TextOverflow? overflow,
  final int? maxLines,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (nicknameEnabled, nicknameMap, anonymizeMutedUsers) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (
          settings.nicknameEnabled,
          settings.nicknameMap,
          settings.anonymizeMutedUsers,
        ),
      ),
    );
    final isMuted = switch (user) {
      UserDetailedNotMeWithRelations(:final isMuted) => isMuted,
      _ => false,
    };
    final displayName = anonymizeMutedUsers && isMuted
        ? t.misskey.mutedUsers
        : nicknameEnabled
        ? nicknameMap['${account.host}/${user.id}'] ?? user.nameOrUsername
        : user.nameOrUsername;

    return Mfm(
      account: account,
      leadingSpans: leadingSpans,
      text: displayName,
      trailingSpans: trailingSpans,
      builder: builder,
      simple: true,
      style: style,
      emojis: user.emojis,
      author: user,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
    );
  }
}
