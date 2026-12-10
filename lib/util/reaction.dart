import 'decode_custom_emoji.dart';
import 'punycode.dart';

String normalizeReactionForCompare(String reaction) {
  final localCustomEmoji = RegExp(r'^:([^:@]+)@\.:$').firstMatch(reaction);
  final normalized = localCustomEmoji == null
      ? reaction
      : ':${localCustomEmoji.group(1)}:';
  return normalized.replaceAll('\ufe0f', '');
}

bool isSameReactionForCompare(String a, String b) {
  return normalizeReactionForCompare(a) == normalizeReactionForCompare(b);
}

String canonicalizeCustomEmojiReaction(String reaction, {String? localHost}) {
  final (name, host) = decodeCustomEmoji(reaction);
  if (name == null) return reaction;
  if (host == null) return ':$name@.:';
  final normalizedHost = toAscii(host.toLowerCase());
  final normalizedLocalHost = localHost == null
      ? null
      : toAscii(localHost.toLowerCase());
  if (normalizedHost == normalizedLocalHost) return ':$name@.:';
  return ':$name@$normalizedHost:';
}

String? findReactionKey(
  Map<String, int> reactions,
  String reaction, {
  String? localHost,
}) {
  final candidates = <String>{
    canonicalizeCustomEmojiReaction(reaction, localHost: localHost),
    normalizeReactionForCompare(reaction),
    reaction,
  };
  for (final candidate in candidates) {
    if (reactions.containsKey(candidate)) return candidate;
  }
  return null;
}
