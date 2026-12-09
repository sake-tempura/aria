import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../provider/listenbrainz_profile_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../util/launch_url.dart';
import 'image_widget.dart';

class const ListenBrainzCard({super.key, required final String username})
    extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(listenBrainzProfileProvider(username)).value;
    if (track == null) return const SizedBox.shrink();
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );
    final theme = Theme.of(context);

    return Card(
      color: colors.panel,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                const Icon(Icons.headphones, size: 18.0),
                const SizedBox(width: 4.0),
                Text(
                  t.aria.listenBrainzProfileTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1.0),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: track.musicbrainzUrl == null
                        ? null
                        : () => launchUrl(ref, track.musicbrainzUrl!),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4.0),
                          child: ImageWidget(
                            url: track.imageUrl.toString(),
                            width: 64.0,
                            height: 64.0,
                            fit: BoxFit.cover,
                            semanticLabel: track.title,
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${t.aria.listenBrainzNowPlaying}: ${track.title}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (track.artist.isNotEmpty)
                                Text(
                                  track.artist,
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (track.listenbrainzUrl != null)
                  IconButton(
                    tooltip: track.title,
                    onPressed: () => launchUrl(ref, track.listenbrainzUrl!),
                    icon: const Icon(Icons.play_arrow),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
