import 'package:aria/util/identifier_links.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfm_parser/mfm_parser.dart';

void main() {
  test('tokenizes Tempura identifier links', () {
    const hash = '0123456789abcdef0123456789abcdef01234567';
    final tokens = tokenizeIdentifierLinks(
      'RJ123456 RG12345 sm123 CVE-2024-12345 JVN12345678 '
      'JVNVU12345678 JVNTA12345678 JVNDB-2024-000001 $hash',
    );
    final urls = tokens
        .where((token) => token.isLink)
        .map((token) => token.url);

    expect(urls, [
      'https://www.dlsite.com/home/work/=/product_id/RJ123456.html',
      'https://www.dlsite.com/home/circle/profile/=/maker_id/RG12345.html',
      'https://www.nicovideo.jp/watch/sm123',
      'https://www.cve.org/CVERecord?id=CVE-2024-12345',
      'https://jvn.jp/jp/JVN12345678/index.html',
      'https://jvn.jp/vu/JVNVU12345678/index.html',
      'https://jvn.jp/ta/JVNTA12345678/index.html',
      'https://jvndb.jvn.jp/en/contents/2024/JVNDB-2024-000001.html',
      'https://github.com/search?q=$hash&type=commits',
    ]);
  });

  test('linkifies normal text nodes recursively', () {
    final result = linkifyIdentifierNodes([
      const MfmText(text: 'before RJ123456 after'),
      const MfmBold(children: [MfmText(text: 'CVE-2024-1234')]),
    ]);

    final firstLink = result[1] as MfmFn;
    expect(
      firstLink.args['url'],
      'https://www.dlsite.com/home/work/=/product_id/RJ123456.html',
    );
    expect((firstLink.children!.single as MfmText).text, 'RJ123456');

    final bold = result.last as MfmBold;
    final boldLink = bold.children!.single as MfmFn;
    expect(
      boldLink.args['url'],
      'https://www.cve.org/CVERecord?id=CVE-2024-1234',
    );
  });

  test('does not linkify inside links or plain nodes', () {
    const link = MfmLink(
      silent: false,
      url: 'https://example.com',
      children: [MfmText(text: 'sm9')],
    );
    const plain = MfmPlain(text: 'RJ123456');

    final result = linkifyIdentifierNodes(const [link, plain]);

    expect(identical(result[0], link), isTrue);
    expect(identical(result[1], plain), isTrue);
  });

  test('linkifies parsed MFM text', () {
    final result = linkifyIdentifierNodes(parse('watch sm9 now'));

    final link = result.whereType<MfmFn>().single;
    expect(link.args['url'], 'https://www.nicovideo.jp/watch/sm9');
  });

  test('does not nest generated identifier links when transformed twice', () {
    final once = linkifyIdentifierNodes(parse('sm9'));
    final twice = linkifyIdentifierNodes(once);

    expect(twice.whereType<MfmFn>(), hasLength(1));
    final link = twice.whereType<MfmFn>().single;
    expect(link.children!.whereType<MfmFn>(), isEmpty);
  });

  test('identifier link fn cannot be written as MFM source', () {
    final nodes = parse(r'$[identifier-link.url=https://example.com sm9]');

    expect(
      nodes.whereType<MfmFn>().any((node) => node.name == identifierLinkFnName),
      isFalse,
    );
  });
}
