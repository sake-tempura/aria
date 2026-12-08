import 'package:collection/collection.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../model/fx_twitter.dart';
import '../../provider/fx_twitter_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../util/fx_twitter.dart';
import '../../util/launch_url.dart';
import 'image_widget.dart';
import 'media_list.dart';
import 'mfm.dart';
import 'time_widget.dart';

class const FxTwitterEmbed({
  super.key,
  required final Account account,
  required final String provider,
  required final String screenName,
  required final String tweetId,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tweet = ref.watch(fxTweetProvider(provider, screenName, tweetId));
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );

    return switch (tweet) {
      AsyncData(:final value) => _FxTweetCard(account: account, tweet: value),
      AsyncError(:final error) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          border: Border.all(color: colors.divider),
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Column(
          children: [
            Icon(Icons.warning_amber, color: colors.warn),
            const SizedBox(height: 4.0),
            Text(t.aria.failedToLoadTweet),
            Text(
              '$error',
              style: DefaultTextStyle.of(context).style
                  .apply(fontSizeFactor: 0.8),
              overflow: TextOverflow.ellipsis,
              maxLines: 3,
            ),
          ],
        ),
      ),
      _ => const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CircularProgressIndicator(),
        ),
      ),
    };
  }
}

class const _FxTweetCard({
  required final Account account,
  required final FxTweet tweet,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );
    final tweetUrl = Uri.tryParse(tweet.url);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: colors.divider),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FxTweetAuthorHeader(account: account, tweet: tweet),
          if (tweet.replyingTo case final replyingTo?
              when replyingTo.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4.0),
              child: InkWell(
                onTap: () {
                  final path = tweet.replyingToStatus != null
                      ? '/$replyingTo/status/${tweet.replyingToStatus}'
                      : '/$replyingTo';
                  launchUrl(ref, Uri.https('twitter.com', path));
                },
                child: Text(
                  '@$replyingTo',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13.0,
                  ),
                ),
              ),
            ),
          _FxTweetContent(account: account, tweet: tweet),
          if (tweet.communityNote case final communityNote?)
            _FxCommunityNote(account: account, note: communityNote),
          const SizedBox(height: 8.0),
          InkWell(
            onTap: tweetUrl != null ? () => launchUrl(ref, tweetUrl) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FxTweetStats(tweet: tweet),
                const SizedBox(height: 4.0),
                Row(
                  children: [
                    if (tweet.createdAt != null)
                      TimeWidget(
                        time: tweet.createdAt,
                        detailed: true,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12.0,
                        ),
                      ),
                    if (_sourceText(tweet.source) case final source?) ...[
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Text(
                          source,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 12.0,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _sourceText(String? source) {
    if (source == null || source.isEmpty) return null;
    final text = html_parser.parse(source).body?.text.trim();
    return text == null || text.isEmpty ? null : text;
  }
}

class const _FxTweetAuthorHeader({
  required final Account account,
  required final FxTweet tweet,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authorUrl = Uri.https('twitter.com', '/${tweet.author.screenName}');
    final tweetUrl = Uri.tryParse(tweet.url);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => launchUrl(ref, authorUrl),
            child: ClipOval(
              child: ImageWidget(
                url: tweet.author.avatarUrl,
                width: 44.0,
                height: 44.0,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: InkWell(
              onTap: () => launchUrl(ref, authorUrl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          tweet.author.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (tweet.author.verified) ...[
                        const SizedBox(width: 4.0),
                        Icon(
                          Icons.verified,
                          size: 16.0,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    '@${tweet.author.screenName}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 13.0,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          if (tweetUrl != null)
            IconButton(
              tooltip: t.aria.openInBrowser,
              onPressed: () => launchUrl(ref, tweetUrl),
              icon: const Icon(Icons.open_in_new),
            ),
        ],
      ),
    );
  }
}

class const _FxTweetContent({
  required final Account account,
  required final FxTweet tweet,
  final bool compact = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final media = tweet.media.all
        .mapIndexed(
          (index, media) =>
              fxTweetMediaToDriveFile(media, tweet, index, tweet.id ?? 'tweet'),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fxTweetTextMfmNodes(processFxTweetText(tweet)) case final nodes?)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Mfm(account: account, nodes: nodes),
          ),
        if (media.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8.0),
              child: MediaList(account: account, files: media),
            ),
          ),
        if (!compact)
          if (tweet.quote case final quote?)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8.0),
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FxTweetAuthorHeader(account: account, tweet: quote),
                  _FxTweetContent(
                    account: account,
                    tweet: quote,
                    compact: true,
                  ),
                  if (quote.communityNote case final communityNote?)
                    _FxCommunityNote(account: account, note: communityNote),
                  _FxTweetStats(tweet: quote),
                ],
              ),
            ),
      ],
    );
  }
}

class const _FxCommunityNote({
  required final Account account,
  required final FxCommunityNote note,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = processFxCommunityNoteText(note);
    if (text == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8.0),
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups, size: 16.0),
              const SizedBox(width: 4.0),
              Text(
                t.aria.communityNote,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Mfm(account: account, nodes: fxTweetTextMfmNodes(text)),
        ],
      ),
    );
  }
}

class const _FxTweetStats({required final FxTweet tweet})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontSize: 12.0,
    );

    return Wrap(
      spacing: 12.0,
      runSpacing: 4.0,
      children: [
        if (tweet.replies case final replies?)
          _FxTweetStat(
            icon: Icons.chat_bubble_outline,
            value: replies,
            style: style,
          ),
        if (tweet.retweets case final retweets?)
          _FxTweetStat(icon: Icons.repeat, value: retweets, style: style),
        if (tweet.quotes case final quotes?)
          _FxTweetStat(icon: Icons.format_quote, value: quotes, style: style),
        if (tweet.likes case final likes?)
          _FxTweetStat(icon: Icons.favorite_border, value: likes, style: style),
        if (tweet.views case final views?)
          _FxTweetStat(
            icon: Icons.visibility_outlined,
            value: views,
            style: style,
          ),
        if (tweet.bookmarks case final bookmarks?)
          _FxTweetStat(
            icon: Icons.bookmark_border,
            value: bookmarks,
            style: style,
          ),
      ],
    );
  }
}

class const _FxTweetStat({
  required final IconData icon,
  required final int value,
  required final TextStyle style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.0, color: style.color),
        const SizedBox(width: 2.0),
        Text(NumberFormat.compact().format(value), style: style),
      ],
    );
  }
}
