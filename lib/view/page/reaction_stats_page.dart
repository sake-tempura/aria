import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../constant/max_content_width.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/api/misskey_provider.dart';
import '../../util/reaction_stats.dart';
import '../widget/emoji_widget.dart';
import '../widget/haptic_feedback_refresh_indicator.dart';
import '../widget/time_widget.dart';

enum _ReactionStatsViewMode { list, chart }

class const ReactionStatsPage({super.key, required final Account account})
    extends HookConsumerWidget {
  static const _pageSize = 20;

  Future<ReactionStatsResponse> _fetch(
    WidgetRef ref,
    ReactionStatsScope scope,
    int offset,
  ) {
    return ref
        .read(misskeyProvider(account))
        .reactionStats(
          ReactionStatsRequest(scope: scope, limit: _pageSize, offset: offset),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = useState(ReactionStatsScope.user);
    final viewMode = useState(_ReactionStatsViewMode.list);
    final refreshToken = useState(0);
    final pages = useState(<ReactionStatsResponse>[]);
    final isLoading = useState(false);
    final error = useState<Object?>(null);
    final loadSerial = useState(0);

    Future<void> load({required bool reset}) async {
      final serial = ++loadSerial.value;
      final offset = reset
          ? 0
          : pages.value.fold<int>(
              0,
              (total, page) => total + page.items.length,
            );
      isLoading.value = true;
      try {
        final response = await _fetch(ref, scope.value, offset);
        if (serial != loadSerial.value || !context.mounted) return;
        pages.value = reset ? [response] : [...pages.value, response];
        error.value = null;
      } catch (e) {
        if (serial == loadSerial.value && context.mounted) {
          error.value = e;
        }
      } finally {
        if (serial == loadSerial.value && context.mounted) {
          isLoading.value = false;
        }
      }
    }

    useEffect(() {
      pages.value = [];
      error.value = null;
      load(reset: true);
      return null;
    }, [scope.value, refreshToken.value]);

    final latest = pages.value.isEmpty ? null : pages.value.last;
    final items = [for (final page in pages.value) ...page.items];
    final donutSegments = buildReactionDonutSegments(
      items,
      includeRemainder: latest == null || items.length < latest.uniqueCount,
    );
    final donutColors = [
      for (var i = 0; i < donutSegments.length; i++)
        HSVColor.fromAHSV(1.0, (i * 47.0) % 360.0, 0.65, 0.9).toColor(),
    ];

    Widget wrapContent(Widget child) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 8.0),
          width: maxContentWidth,
          child: child,
        ),
      );
    }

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
                child: Column(
                  children: [
                    SegmentedButton<ReactionStatsScope>(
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
                    const SizedBox(height: 8.0),
                    SegmentedButton<_ReactionStatsViewMode>(
                      segments: [
                        ButtonSegment(
                          value: _ReactionStatsViewMode.list,
                          icon: const Icon(Icons.list),
                          label: Text(t.aria.reactionStatsListView),
                        ),
                        ButtonSegment(
                          value: _ReactionStatsViewMode.chart,
                          icon: const Icon(Icons.donut_small),
                          label: Text(t.aria.reactionStatsChartView),
                        ),
                      ],
                      selected: {viewMode.value},
                      onSelectionChanged: (value) =>
                          viewMode.value = value.first,
                    ),
                  ],
                ),
              ),
            ),
            if (pages.value.isEmpty && isLoading.value)
              const Center(child: CircularProgressIndicator())
            else if (error.value != null && pages.value.isEmpty)
              wrapContent(
                ListTile(
                  leading: const Icon(Icons.error),
                  title: Text('${error.value}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () => refreshToken.value++,
                  ),
                ),
              )
            else if (latest != null) ...[
              wrapContent(
                ListTile(
                  title: Text(
                    '${t.aria.reactionStatsTotal}: ${latest.totalCount} / '
                    '${t.aria.reactionStatsUnique}: ${latest.uniqueCount}',
                  ),
                  subtitle: TimeWidget(time: latest.generatedAt),
                ),
              ),
              if (viewMode.value == _ReactionStatsViewMode.chart)
                wrapContent(
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 220.0,
                            height: 220.0,
                            child: CustomPaint(
                              painter: _ReactionDonutPainter(
                                segments: donutSegments,
                                colors: donutColors,
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${latest.totalCount}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall,
                                    ),
                                    Text(t.aria.reactionStatsTotal),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16.0),
                          for (final (index, segment) in donutSegments.indexed)
                            ListTile(
                              dense: true,
                              leading: Container(
                                width: 16.0,
                                height: 16.0,
                                decoration: BoxDecoration(
                                  color: donutColors[index],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              title: segment.isOther
                                  ? Text(t.misskey.other)
                                  : Row(
                                      children: [
                                        EmojiWidget(
                                          account: account,
                                          emoji: segment.label,
                                          style: const TextStyle(
                                            fontSize: 18.0,
                                          ),
                                        ),
                                        const SizedBox(width: 8.0),
                                        Flexible(child: Text(segment.label)),
                                      ],
                                    ),
                              trailing: Text(
                                '${segment.percentage.toStringAsFixed(1)}%',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                ...items.map(
                  (item) => wrapContent(
                    ListTile(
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
              if (latest.hiddenTypesCount > 0)
                wrapContent(
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      children: [
                        Text(
                          t.aria.reactionStatsHiddenTypes(
                            count: latest.hiddenTypesCount,
                          ),
                        ),
                        const SizedBox(height: 8.0),
                        FilledButton.icon(
                          onPressed: isLoading.value
                              ? null
                              : () => load(reset: false),
                          icon: isLoading.value
                              ? const SizedBox(
                                  width: 16.0,
                                  height: 16.0,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.0,
                                  ),
                                )
                              : const Icon(Icons.expand_more),
                          label: Text(t.misskey.showMore),
                        ),
                      ],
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

class _ReactionDonutPainter({
  required final List<ReactionDonutSegment> segments,
  required final List<Color> colors,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    if (segments.isEmpty) return;
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 8.0;
    final strokeWidth = math.min(size.width, size.height) * 0.14;
    final rect = Rect.fromCircle(center: center, radius: radius);
    var start = -math.pi / 2;
    final totalPercentage = segments.fold<double>(
      0.0,
      (sum, segment) => sum + segment.percentage,
    );
    for (final (index, segment) in segments.indexed) {
      if (segment.percentage <= 0 || totalPercentage <= 0) continue;
      final sweep = segment.percentage / totalPercentage * math.pi * 2;
      final gap = segments.length > 1 ? 0.015 : 0.0;
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(0.0, sweep - gap),
        false,
        Paint()
          ..color = colors[index]
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_ReactionDonutPainter oldDelegate) {
    return oldDelegate.segments != segments || oldDelegate.colors != colors;
  }
}
