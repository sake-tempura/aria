import 'package:misskey_dart/misskey_dart.dart';

class const ReactionDonutSegment({
  required final String label,
  required final double percentage,
  required final bool isOther,
});

List<ReactionDonutSegment> buildReactionDonutSegments(
  List<ReactionStatsItem> items, {
  int maxSegments = 8,
  bool includeRemainder = true,
}) {
  if (items.isEmpty || maxSegments < 2) return [];
  final visible = items.take(maxSegments - 1).toList();
  final grouped = items.skip(maxSegments - 1).toList();
  final segments = [
    for (final item in visible)
      ReactionDonutSegment(
        label: item.reaction,
        percentage: item.percentage,
        isOther: false,
      ),
  ];
  final remainder =
      100.0 -
      segments.fold<double>(0.0, (sum, segment) => sum + segment.percentage);
  if (grouped.isNotEmpty || (includeRemainder && remainder > 0.01)) {
    segments.add(
      ReactionDonutSegment(
        label: 'other',
        percentage: remainder.clamp(0.0, 100.0),
        isOther: true,
      ),
    );
  }
  return segments;
}
