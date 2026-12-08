import 'dart:async';

import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../extension/string_extension.dart';
import '../util/safe_to_katakana.dart';
import 'custom_emoji_index_provider.dart';
import 'emojis_notifier_provider.dart';

part 'search_custom_emojis_provider.g.dart';

typedef _NegativeToken = ({String value, bool nameOnly});

({List<String> positive, List<_NegativeToken> negative}) _parseQuery(
  String query,
) {
  final positive = <String>[];
  final negative = <_NegativeToken>[];
  for (final token in query.trim().split(RegExp(r'\s+'))) {
    if (token.isEmpty) continue;
    if (token.startsWith('-') && token.length > 1) {
      negative.add((value: token.substring(1), nameOnly: false));
    } else if (!token.startsWith('-') && token.contains('-')) {
      final index = token.indexOf('-');
      final positivePart = token.substring(0, index);
      final negativePart = token.substring(index + 1);
      if (positivePart.isNotEmpty) positive.add(positivePart);
      if (negativePart.isNotEmpty) {
        negative.add((value: negativePart, nameOnly: true));
      }
    } else {
      positive.add(token);
    }
  }
  return (positive: positive, negative: negative);
}

bool _containsTerm(String source, String term) {
  final hankakuSource = source.toHankaku().toLowerCase();
  final kanaSource = safeToKatakana(hankakuSource);
  final kanaTerm = safeToKatakana(term);
  return hankakuSource.contains(term) || kanaSource.contains(kanaTerm);
}

bool _isExcluded(Emoji emoji, List<_NegativeToken> negative) {
  return negative.any((token) {
    if (_containsTerm(emoji.name, token.value)) return true;
    return !token.nameOnly &&
        emoji.aliases.any((alias) => _containsTerm(alias, token.value));
  });
}

Set<String> _filterExcluded(
  Iterable<String> names,
  Map<String, Emoji> emojis,
  List<_NegativeToken> negative,
) {
  if (negative.isEmpty) return names.toSet();
  return names.where((name) {
    final emoji = emojis[name];
    return emoji == null || !_isExcluded(emoji, negative);
  }).toSet();
}

@riverpod
Set<String> searchCustomEmojis(Ref ref, String host, String query) {
  final link = ref.keepAlive();
  Timer? timer;
  ref.onCancel(() => timer = Timer(const Duration(minutes: 1), link.close));
  ref.onResume(() => timer?.cancel());
  ref.onDispose(() => timer?.cancel());
  if (query.isEmpty) {
    return {};
  }
  final customEmojiIndex = ref.watch(customEmojiIndexProvider(host)).value;
  final emojis = ref.watch(emojisNotifierProvider(host)).value;
  if (customEmojiIndex == null || emojis == null) {
    return {};
  }
  const maxEmojis = 50;
  final parsed = _parseQuery(
    query.replaceAll(':', '').toHankaku().toLowerCase(),
  );
  if (parsed.positive.isEmpty && parsed.negative.isEmpty) {
    return {};
  }
  final hasNegative = parsed.negative.isNotEmpty;
  final result = <String>{};
  if (parsed.positive.isEmpty) {
    result.addAll(emojis.keys);
  } else {
    final hankakuQuery = parsed.positive.join(' ');
    final kanaQuery = safeToKatakana(hankakuQuery);
    result.addAll({
      ...?customEmojiIndex[hankakuQuery],
      ...?customEmojiIndex[kanaQuery],
    });
    if (hasNegative || result.length < maxEmojis) {
      if (hankakuQuery.length == 1) {
        for (final entry in customEmojiIndex.entries) {
          if (entry.key.startsWith(hankakuQuery)) {
            result.addAll(entry.value);
            if (!hasNegative && result.length >= maxEmojis) break;
          } else if (entry.key.startsWith(kanaQuery)) {
            result.addAll(entry.value);
            if (!hasNegative && result.length >= maxEmojis) break;
          }
        }
      } else {
        final hankakuKeywords = hankakuQuery.split(RegExp(r'\s'));
        final kanaKeywords = kanaQuery.split(RegExp(r'\s'));
        for (final entry in customEmojiIndex.entries) {
          if (hankakuKeywords.every(entry.key.contains)) {
            result.addAll(entry.value);
            if (!hasNegative && result.length >= maxEmojis) break;
          } else if (kanaKeywords.every(entry.key.contains)) {
            result.addAll(entry.value);
            if (!hasNegative && result.length >= maxEmojis) break;
          }
        }
      }
    }
  }

  final filtered = _filterExcluded(result, emojis, parsed.negative);
  return filtered.length <= maxEmojis
      ? filtered
      : filtered.take(maxEmojis).toSet();
}
