import 'package:aria/util/reaction_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

ReactionStatsItem item(String reaction, double percentage) {
  return ReactionStatsItem(
    rank: 1,
    reaction: reaction,
    count: 1,
    percentage: percentage,
  );
}

void main() {
  group('buildReactionDonutSegments', () {
    test('should return empty for empty stats', () {
      expect(buildReactionDonutSegments(const []), isEmpty);
    });

    test('should group reactions after the visible segments into other', () {
      final segments = buildReactionDonutSegments([
        item('a', 30),
        item('b', 20),
        item('c', 10),
        item('d', 5),
      ], maxSegments: 3);

      expect(segments.map((segment) => segment.label), ['a', 'b', 'other']);
      expect(segments.last.percentage, closeTo(50, 0.001));
      expect(segments.last.isOther, isTrue);
    });

    test('should include unshown reactions in other', () {
      final segments = buildReactionDonutSegments([
        item('a', 60),
        item('b', 20),
      ]);

      expect(segments.map((segment) => segment.label), ['a', 'b', 'other']);
      expect(segments.last.percentage, closeTo(20, 0.001));
    });

    test(
      'should not add rounding remainder when all reaction types are loaded',
      () {
        final segments = buildReactionDonutSegments([
          item('a', 66.7),
          item('b', 33.3),
        ], includeRemainder: false);

        expect(segments.map((segment) => segment.label), ['a', 'b']);
      },
    );

    test('should not add other when visible percentages total 100', () {
      final segments = buildReactionDonutSegments([
        item('a', 60),
        item('b', 40),
      ]);

      expect(segments.map((segment) => segment.label), ['a', 'b']);
    });
  });
}
