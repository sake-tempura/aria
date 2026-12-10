import 'package:collection/collection.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../extension/text_style_extension.dart';
import '../../extension/user_avatar_decoration_extension.dart';
import '../../model/account.dart';
import '../../provider/api/meta_notifier_provider.dart';
import '../../provider/api/tempura_mutes_notifier_provider.dart';
import '../../provider/data_saver_provider.dart';
import '../../provider/general_settings_notifier_provider.dart';
import '../../provider/server_url_notifier_provider.dart';
import '../../provider/static_image_url_provider.dart';
import '../../util/get_average_color.dart';
import 'avatar_decorations.dart';
import 'cat_avatar.dart';
import 'image_widget.dart';
import 'online_indicator.dart';

class const UserAvatar({
  super.key,
  required final Account account,
  required final User user,
  final double? size,
  final List<UserAvatarDecoration>? decorations,
  final bool forceShowDecoration = false,
  final bool showOnlineIndicator = false,
  final void Function()? onTap,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = this.size ?? DefaultTextStyle.of(context).style.lineHeight;
    final (
      showAvatarDecorations,
      squareAvatars,
      disableShowingAnimatedImages,
      showOnlineStatus,
      enableHapticFeedback,
      anonymizeMutedUsers,
    ) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (
          settings.showAvatarDecorations,
          settings.squareAvatars,
          settings.disableShowingAnimatedImages,
          settings.showOnlineStatus,
          settings.enableHapticFeedback,
          settings.anonymizeMutedUsers,
        ),
      ),
    );
    final isMuted = switch (user) {
      UserDetailedNotMeWithRelations(:final isMuted) => isMuted,
      _ => false,
    };
    final anonymize = anonymizeMutedUsers && isMuted;
    final useStaticImage =
        disableShowingAnimatedImages ||
        ref.watch(dataSaverProvider.select((dataSaver) => dataSaver.avatar));
    final serverUrl = ref.watch(serverUrlNotifierProvider(account.host));
    final metaIconUrl = ref
        .watch(metaNotifierProvider(account.host))
        .value
        ?.iconUrl;
    final serverIconUrl = switch (metaIconUrl) {
      final iconUrl? when iconUrl.hasAuthority => iconUrl,
      final iconUrl? => serverUrl.resolveUri(iconUrl),
      _ => serverUrl.replace(path: 'favicon.ico'),
    };
    final url = anonymize
        ? serverIconUrl
        : useStaticImage
        ? ref.watch(
            staticImageUrlProvider(account.host, user.avatarUrl.toString()),
          )
        : user.avatarUrl;
    final blurHash = anonymize ? null : user.avatarBlurhash;
    final isDecorationMuted =
        ref
            .watch(avatarDecorationMutedUserIdsProvider(account))
            .value
            ?.contains(user.id) ??
        false;
    final decorationsGrouped =
        (forceShowDecoration || showAvatarDecorations) &&
            !isDecorationMuted &&
            !anonymize
        ? (this.decorations ?? user.avatarDecorations).groupListsBy(
            (decoration) => decoration.isBelowAvatar,
          )
        : null;
    final decorations = decorationsGrouped?[false];
    final decorationsBelowAvatar = decorationsGrouped?[true];
    final borderRadius = BorderRadius.circular(
      squareAvatars ? size * 0.2 : size,
    );

    if (user.isCat && !anonymize) {
      final catEarColor = blurHash != null
          ? getAverageColor(blurHash)
          : Theme.of(context).colorScheme.primary;

      return CatAvatar(
        account: account,
        url: url,
        blurHash: blurHash,
        catEarColor: catEarColor,
        decorations: decorations,
        decorationsBelowAvatar: decorationsBelowAvatar,
        showOnlineStatus: showOnlineIndicator && showOnlineStatus,
        onlineStatus: user.onlineStatus,
        enableHapticFeedback: enableHapticFeedback,
        size: size,
        borderRadius: borderRadius,
        onTap: onTap,
        disableAnimations: useStaticImage,
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: Stack(
        children: [
          if (decorationsBelowAvatar case final decorations?)
            AvatarDecorations(
              account: account,
              decorations: decorations,
              size: size,
            ),
          ClipRRect(
            borderRadius: borderRadius,
            child: ImageWidget(
              url: url?.toString(),
              blurHash: blurHash,
              height: size,
              width: size,
              fit: BoxFit.cover,
              blurHashDecodingSize: 16,
              disableAnimations: useStaticImage,
            ),
          ),
          if (decorations case final decorations?)
            AvatarDecorations(
              account: account,
              decorations: decorations,
              size: size,
            ),
          if (showOnlineIndicator && showOnlineStatus && !anonymize)
            Positioned(
              left: 0.0,
              bottom: 0.0,
              child: OnlineIndicator(
                onlineStatus: user.onlineStatus,
                size: size * 0.2,
              ),
            ),
        ],
      ),
    );
  }
}
