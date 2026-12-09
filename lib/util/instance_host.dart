import 'punycode.dart';

String normalizeInstanceHost(String host) {
  final trimmed = host.trim().toLowerCase();
  final withoutTrailingDot = trimmed.endsWith('.')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  return toAscii(withoutTrailingDot).toLowerCase();
}

bool isBlockedInstanceHost(List<String> blockedInstances, String host) {
  return blockedInstances.contains(normalizeInstanceHost(host));
}
