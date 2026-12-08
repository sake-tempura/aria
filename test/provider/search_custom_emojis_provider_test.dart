import 'package:aria/provider/custom_emoji_index_provider.dart';
import 'package:aria/provider/emojis_notifier_provider.dart';
import 'package:aria/provider/search_custom_emojis_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  const host = 'misskey.tld';

  ProviderContainer createContainer([Map<String, Emoji>? customEmojis]) {
    return ProviderContainer.test(
      overrides: [
        emojisNotifierProvider(host).overrideWithBuild(
          (_, _) =>
              customEmojis ??
              {
                'foo_cat': const Emoji(name: 'foo_cat', aliases: ['neko']),
                'bar_cat': const Emoji(
                  name: 'bar_cat',
                  aliases: ['cat', 'fooish'],
                ),
                'dog': const Emoji(name: 'dog', aliases: ['inu']),
              },
        ),
      ],
    );
  }

  Future<Set<String>> search(ProviderContainer container, String query) async {
    await container.read(customEmojiIndexProvider(host).future);
    final result = container.read(searchCustomEmojisProvider(host, query));
    return result;
  }

  test('keeps normal custom emoji search results', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    expect(await search(container, 'cat'), {'foo_cat', 'bar_cat'});
    expect(await search(container, ':cat:'), {'foo_cat', 'bar_cat'});
  });

  test('excludes leading negative terms from names and aliases', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    expect(await search(container, 'cat -neko'), {'bar_cat'});
    expect(await search(container, 'cat -foo'), isEmpty);
  });

  test('inline negative terms only exclude names', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    expect(await search(container, 'cat-foo'), {'bar_cat'});
  });

  test('supports negative-only queries', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    expect(await search(container, '-foo'), {'dog'});
    expect(await search(container, '-neko'), {'bar_cat', 'dog'});
  });

  test('does not count excluded emojis toward the result limit', () async {
    final container = createContainer({
      for (var i = 0; i < 55; i++)
        'foocat$i': Emoji(name: 'foocat$i', aliases: const []),
      'barcat': const Emoji(name: 'barcat', aliases: []),
    });
    addTearDown(container.dispose);

    expect(await search(container, 'cat -foo'), {'barcat'});
  });
}
