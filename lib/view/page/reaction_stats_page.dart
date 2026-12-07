import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/misskey_provider.dart';
import '../widget/emoji_widget.dart';
import '../widget/haptic_feedback_refresh_indicator.dart';
import '../widget/time_widget.dart';

class const ReactionStatsPage({super.key, required final Account account})
    extends HookConsumerWidget {
  Future<ReactionStatsResponse> _fetch(
    WidgetRef ref,
    ReactionStatsScope scope,
  ) {
    return ref
        .read(misskeyProvider(account))
        .reactionStats(ReactionStatsRequest(scope: scope, limit: 50));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = useState(ReactionStatsScope.user);
    final refreshToken = useState(0);
    final stats = useFuture(
      useMemoized(() => _fetch(ref, scope.value), [
        scope.value,
        refreshToken.value,
      ]),
    );
    final data = stats.data;

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.reactionStats)),
      body: HapticFeedbackRefreshIndicator(
        onRefresh: () async => refreshToken.value++,
        child: ListView(
          children: [
            const SizedBox(height: 8.0),
            Center(
              child: Container(
                margin: const EdgeInsets.all(8.0),
                width: maxContentWidth,
                child: SegmentedButton<ReactionStatsScope>(
                  segments: [
                    ButtonSegment(
                      value: ReactionStatsScope.user,
                      label: Text(t.misskey.user),
                    ),
                    ButtonSegment(
                      value: ReactionStatsScope.site,
                      label: Text(t.misskey.instance),
                    ),
                  ],
                  selected: {scope.value},
                  onSelectionChanged: (value) => scope.value = value.first,
                ),
              ),
            ),
            if (!stats.hasData)
              const Center(child: CircularProgressIndicator())
            else if (data != null) ...[
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  width: maxContentWidth,
                  child: ListTile(
                    title: Text(
                      '${t.aria.reactionStatsTotal}: ${data.totalCount} / '
                      '${t.aria.reactionStatsUnique}: ${data.uniqueCount}',
                    ),
                    subtitle: TimeWidget(time: data.generatedAt),
                  ),
                ),
              ),
              ...data.items.map(
                (item) => Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8.0),
                    width: maxContentWidth,
                    child: ListTile(
                      leading: SizedBox(
                        width: 40.0,
                        child: Center(
                          child: EmojiWidget(
                            account: account,
                            emoji: item.reaction,
                            style: const TextStyle(fontSize: 24.0),
                          ),
                        ),
                      ),
                      title: Text(item.reaction),
                      subtitle: LinearProgressIndicator(
                        value: item.percentage / 100,
                      ),
                      trailing: Text(
                        '${item.count} (${item.percentage.toStringAsFixed(1)}%)',
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
            ],
          ],
        ),
      ),
    );
  }
}
