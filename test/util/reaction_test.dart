import 'package:aria/util/reaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeReactionForCompare', () {
    test('normalizes local custom emoji host marks', () {
      expect(normalizeReactionForCompare(':emoji@.:'), ':emoji:');
      expect(normalizeReactionForCompare(':emoji:'), ':emoji:');
      expect(isSameReactionForCompare(':emoji@.:', ':emoji:'), isTrue);
    });

    test('keeps remote custom emoji hosts significant', () {
      expect(
        isSameReactionForCompare(
          ':emoji@misskey2.tld:',
          ':emoji@misskey3.tld:',
        ),
        isFalse,
      );
      expect(
        isSameReactionForCompare(':emoji@misskey2.tld:', ':emoji@.:'),
        isFalse,
      );
    });

    test('ignores unicode variation selectors', () {
      expect(isSameReactionForCompare('❤️', '❤'), isTrue);
    });
  });

  group('canonicalizeCustomEmojiReaction', () {
    test('canonicalizes local custom emoji reactions', () {
      expect(canonicalizeCustomEmojiReaction(':emoji:'), ':emoji@.:');
      expect(canonicalizeCustomEmojiReaction(':emoji@.:'), ':emoji@.:');
    });

    test('preserves and normalizes remote custom emoji hosts', () {
      expect(
        canonicalizeCustomEmojiReaction(':emoji@Misskey2.tld:'),
        ':emoji@misskey2.tld:',
      );
    });

    test('canonicalizes the local host to the local host mark', () {
      expect(
        canonicalizeCustomEmojiReaction(
          ':emoji@Misskey.tld:',
          localHost: 'misskey.tld',
        ),
        ':emoji@.:',
      );
    });

    test('keeps unicode emoji reactions unchanged', () {
      expect(canonicalizeCustomEmojiReaction('❤'), '❤');
    });
  });
}
