import 'package:collection/collection.dart';

Uri? normalizeClientMediaProxyUrl(String input) {
  final value = input.trim();
  if (value.isEmpty || value.length > 256) return null;
  const forbiddenChars = {' ', '\t', '\n', '\r', '"', "'", '(', ')', '\\'};
  if (value.codeUnits.any((unit) => unit <= 0x1f || unit == 0x7f) ||
      value.split('').any(forbiddenChars.contains)) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !(uri.isScheme('http') || uri.isScheme('https')) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  final host = uri.host.endsWith('.')
      ? uri.host.substring(0, uri.host.length - 1)
      : uri.host;
  var path = uri.path.replaceAll(RegExp('/+'), '/');
  if (path == '/') {
    path = '';
  } else if (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return uri.replace(host: host, path: path);
}

bool isServerProxyLoop(Uri proxyUrl, Uri serverUrl) {
  if (proxyUrl.host != serverUrl.host) return false;
  return proxyUrl.path.isEmpty ||
      proxyUrl.path == '/' ||
      proxyUrl.pathSegments.firstOrNull == 'proxy';
}
