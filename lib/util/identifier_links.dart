import 'package:mfm_parser/mfm_parser.dart';

const identifierLinkFnName = 'identifier-link';

class const IdentifierLinkToken({
  required final String text,
  final String? url,
}) {
  bool get isLink => url != null;
}

class const _IdentifierMatcher({
  required final RegExp pattern,
  required final String Function(String value) buildUrl,
});

final _identifierMatchers = [
  _IdentifierMatcher(
    pattern: RegExp(r'[RVB][JE]\d{6,}'),
    buildUrl: (value) =>
        'https://www.dlsite.com/home/work/=/product_id/$value.html',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'[RVB][G]\d{5,}'),
    buildUrl: (value) =>
        'https://www.dlsite.com/home/circle/profile/=/maker_id/$value.html',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'sm\d+'),
    buildUrl: (value) => 'https://www.nicovideo.jp/watch/$value',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'CVE-\d{4}-\d{4,}', caseSensitive: false),
    buildUrl: (value) => 'https://www.cve.org/CVERecord?id=$value',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'JVN[#\d]{8,}', caseSensitive: false),
    buildUrl: (value) =>
        'https://jvn.jp/jp/${value.replaceAll('#', '')}/index.html',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'JVNVU[#\d]{8,}', caseSensitive: false),
    buildUrl: (value) =>
        'https://jvn.jp/vu/${value.replaceAll('#', '')}/index.html',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'JVNTA[#\d]{8,}', caseSensitive: false),
    buildUrl: (value) =>
        'https://jvn.jp/ta/${value.replaceAll('#', '')}/index.html',
  ),
  _IdentifierMatcher(
    pattern: RegExp(r'JVNDB-\d{4}-\d{6}', caseSensitive: false),
    buildUrl: (value) {
      final year = RegExp(r'\d{4}').firstMatch(value)?[0];
      return 'https://jvndb.jvn.jp/en/contents/$year/$value.html';
    },
  ),
  _IdentifierMatcher(
    pattern: RegExp('[0-9a-f]{40}', caseSensitive: false),
    buildUrl: (value) => 'https://github.com/search?q=$value&type=commits',
  ),
];

List<IdentifierLinkToken> _applyIdentifierMatcher(
  List<IdentifierLinkToken> tokens,
  _IdentifierMatcher matcher,
) {
  return tokens.expand((token) {
    if (token.isLink) return [token];

    final matches = matcher.pattern.allMatches(token.text).toList();
    if (matches.isEmpty) return [token];

    final result = <IdentifierLinkToken>[];
    var currentIndex = 0;
    for (final match in matches) {
      if (match.start > currentIndex) {
        result.add(
          IdentifierLinkToken(
            text: token.text.substring(currentIndex, match.start),
          ),
        );
      }
      final value = match[0]!;
      result.add(
        IdentifierLinkToken(text: value, url: matcher.buildUrl(value)),
      );
      currentIndex = match.end;
    }
    if (currentIndex < token.text.length) {
      result.add(IdentifierLinkToken(text: token.text.substring(currentIndex)));
    }
    return result;
  }).toList();
}

List<IdentifierLinkToken> tokenizeIdentifierLinks(String text) {
  var tokens = [IdentifierLinkToken(text: text)];
  for (final matcher in _identifierMatchers) {
    tokens = _applyIdentifierMatcher(tokens, matcher);
  }
  return tokens;
}

List<MfmNode> linkifyIdentifierNodes(List<MfmNode> nodes) {
  return nodes.expand(_linkifyIdentifierNode).toList();
}

List<MfmNode>? _linkifyNullableIdentifierNodes(List<MfmNode>? nodes) {
  return nodes == null ? null : linkifyIdentifierNodes(nodes);
}

List<MfmInline> _linkifyInlineIdentifierNodes(List<MfmNode>? nodes) {
  return linkifyIdentifierNodes(nodes ?? const []).cast<MfmInline>().toList();
}

Iterable<MfmNode> _linkifyIdentifierNode(MfmNode node) sync* {
  if (node case MfmText(:final text)) {
    final tokens = tokenizeIdentifierLinks(text);
    if (tokens.length == 1 && !tokens.first.isLink) {
      yield node;
      return;
    }
    for (final token in tokens) {
      if (token.isLink) {
        yield MfmFn(
          name: identifierLinkFnName,
          args: {'url': token.url!},
          children: [MfmText(text: token.text)],
        );
      } else if (token.text.isNotEmpty) {
        yield MfmText(text: token.text);
      }
    }
    return;
  }

  if (node case MfmLink()) {
    yield node;
    return;
  }
  if (node case MfmFn(name: identifierLinkFnName)) {
    yield node;
    return;
  }
  if (node case MfmQuote(:final children)) {
    yield MfmQuote(children: linkifyIdentifierNodes(children ?? const []));
    return;
  }
  if (node case MfmCenter(:final children)) {
    yield MfmCenter(children: _linkifyNullableIdentifierNodes(children));
    return;
  }
  if (node case MfmBold(:final children)) {
    yield MfmBold(children: _linkifyInlineIdentifierNodes(children));
    return;
  }
  if (node case MfmSmall(:final children)) {
    yield MfmSmall(children: _linkifyInlineIdentifierNodes(children));
    return;
  }
  if (node case MfmItalic(:final children)) {
    yield MfmItalic(children: _linkifyInlineIdentifierNodes(children));
    return;
  }
  if (node case MfmStrike(:final children)) {
    yield MfmStrike(children: _linkifyInlineIdentifierNodes(children));
    return;
  }
  if (node case MfmFn(:final name, :final args, :final children)) {
    yield MfmFn(
      name: name,
      args: args,
      children: _linkifyNullableIdentifierNodes(children),
    );
    return;
  }

  yield node;
}
