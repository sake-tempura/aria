import 'package:aria/model/fx_twitter.dart';
import 'package:aria/util/fx_twitter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfm_parser/mfm_parser.dart';

void main() {
  test('normalizes FxTwitter providers', () {
    expect(normalizeFxTwitterEmbedProvider('FxTwitter.com'), 'fxtwitter.com');
    expect(
      normalizeFxTwitterEmbedProvider('fx.example.com.'),
      'fx.example.com',
    );
    expect(normalizeFxTwitterEmbedProvider('https://fxtwitter.com'), isNull);
    expect(normalizeFxTwitterEmbedProvider('user@fxtwitter.com'), isNull);
    expect(normalizeFxTwitterEmbedProvider('fxtwitter.com/path'), isNull);
    expect(normalizeFxTwitterEmbedProvider(''), isNull);
  });

  test('extracts tweet info from supported URL forms', () {
    final simple = extractFxTweetInfo(
      Uri.parse('https://x.com/alice/status/1234567890'),
    );
    expect(simple?.screenName, 'alice');
    expect(simple?.tweetId, '1234567890');

    final trailing = extractFxTweetInfo(
      Uri.parse('https://mobile.twitter.com/alice/statuses/1234567890/photo/1'),
    );
    expect(trailing?.tweetId, '1234567890');

    expect(
      extractFxTweetInfo(Uri.parse('https://x.com/alice/status/abc')),
      isNull,
    );
    expect(
      extractFxTweetInfo(Uri.parse('https://www.x.com/alice/status/123')),
      isNull,
    );
    expect(
      extractFxTweetInfo(Uri.parse('https://x.com/i/web/status/1234567890')),
      isNull,
    );
    expect(
      extractTweetId(Uri.parse('https://x.com/i/web/status/1234567890')),
      '1234567890',
    );
    expect(
      extractTweetId(
        Uri.parse('https://twitter.com/alice/status/1234567890/photo/1'),
      ),
      '1234567890',
    );
  });

  test('parses a tweet response recursively', () {
    final tweet = FxTweet.fromJson({
      'text': 'hello',
      'author': {
        'name': 'Author',
        'screen_name': 'author',
        'avatar_url': 'https://example.com/avatar.png',
        'verification': {'verified': true},
      },
      'created_timestamp': 1700000000,
      'created_at': '2023-11-14T22:13:20.000Z',
      'lang': 'en',
      'url': 'https://x.com/author/status/1',
      'possibly_sensitive': true,
      'is_note_tweet': false,
      'community_note': {
        'text': 'see https://example.com/evidence',
        'entities': [
          {
            'fromIndex': 4,
            'toIndex': 29,
            'ref': {
              'type': 'url',
              'url': 'https://example.com/evidence',
              'urlType': 'external',
            },
          },
        ],
      },
      'media': {
        'all': [
          {
            'type': 'photo',
            'url': 'https://pbs.twimg.com/media/image.png',
            'width': 100,
            'height': 200,
            'altText': 'alt',
          },
        ],
      },
      'replies': 1,
      'retweets': 2,
      'likes': 3,
      'quote': {
        'text': 'quoted',
        'author': {
          'name': 'Quoted',
          'screen_name': 'quoted',
          'avatar_url': 'https://example.com/quoted.png',
        },
        'created_timestamp': 1700000001,
        'created_at': '2023-11-14T22:13:21.000Z',
        'lang': 'en',
        'url': 'https://x.com/quoted/status/2',
        'is_note_tweet': false,
        'community_note': null,
      },
    });

    expect(tweet.author.verified, isTrue);
    expect(tweet.createdAt, DateTime.utc(2023, 11, 14, 22, 13, 20));
    expect(tweet.media.all.single.width, 100);
    expect(tweet.quote?.text, 'quoted');
    expect(tweet.possiblySensitive, isTrue);
  });

  test('processes raw text facets into nodes and removes media links', () {
    const tweet = FxTweet(
      text: 'fallback',
      author: FxTweetAuthor(
        name: 'Author',
        screenName: 'author',
        avatarUrl: '',
      ),
      createdAt: null,
      lang: 'en',
      url: '',
      rawText: FxTweetRawText(
        text: 'hi @alice #tag https://t.co/photo',
        displayEnd: 33,
        facets: [
          FxTweetTextFacet(
            type: 'mention',
            start: 3,
            end: 9,
            screenName: 'alice',
          ),
          FxTweetTextFacet(type: 'hashtag', start: 10, end: 14, text: '#tag'),
          FxTweetTextFacet(type: 'media', start: 15, end: 33),
        ],
      ),
    );

    expect(processFxTweetTextNodes(tweet), [
      const MfmText(text: 'hi '),
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/alice',
        children: [MfmText(text: '@alice')],
      ),
      const MfmText(text: ' '),
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/hashtag/tag',
        children: [MfmText(text: '#tag')],
      ),
    ]);
  });

  test('converts note tweet unicode scalar facets after emoji', () {
    const tweet = FxTweet(
      text: 'fallback',
      author: FxTweetAuthor(
        name: 'Author',
        screenName: 'author',
        avatarUrl: '',
      ),
      createdAt: null,
      lang: 'en',
      url: '',
      isNoteTweet: true,
      rawText: FxTweetRawText(
        text: 'hi 😀 #tag',
        displayEnd: 10,
        facets: [
          FxTweetTextFacet(type: 'hashtag', start: 5, end: 9, text: '#tag'),
        ],
      ),
    );

    expect(processFxTweetTextNodes(tweet), [
      const MfmText(text: 'hi '),
      const MfmUnicodeEmoji(emoji: '😀'),
      const MfmText(text: ' '),
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/hashtag/tag',
        children: [MfmText(text: '#tag')],
      ),
    ]);
  });

  test('keeps bracketed headline text outside a following mention link', () {
    const tweet = FxTweet(
      text: 'fallback',
      author: FxTweetAuthor(
        name: 'Author',
        screenName: 'author',
        avatarUrl: '',
      ),
      createdAt: null,
      lang: 'en',
      url: '',
      rawText: FxTweetRawText(
        text: '[速報] hi @alice',
        facets: [
          FxTweetTextFacet(
            type: 'mention',
            start: 8,
            end: 14,
            screenName: 'alice',
          ),
        ],
      ),
    );

    expect(processFxTweetTextNodes(tweet), [
      const MfmText(text: '[速報] hi '),
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/alice',
        children: [MfmText(text: '@alice')],
      ),
    ]);
  });

  test('keeps MFM-looking tweet text and link labels literal', () {
    final nodes = processPlainFxTweetTextNodes(
      '<small>literal</small> <plain>例</plain> @alice',
    );

    expect(nodes, [
      const MfmText(text: '<small>literal</small> <plain>例</plain> '),
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/alice',
        children: [MfmText(text: '@alice')],
      ),
    ]);
  });

  test('keeps facet link URLs with balanced parentheses intact', () {
    const tweet = FxTweet(
      text: 'fallback',
      author: FxTweetAuthor(
        name: 'Author',
        screenName: 'author',
        avatarUrl: '',
      ),
      createdAt: null,
      lang: 'en',
      url: '',
      rawText: FxTweetRawText(
        text: 'see https://t.co/x',
        facets: [
          FxTweetTextFacet(
            type: 'url',
            start: 4,
            end: 18,
            display: 'source',
            replacement: 'https://example.com/wiki/Foo_(bar)',
          ),
        ],
      ),
    );

    expect(processFxTweetTextNodes(tweet), [
      const MfmText(text: 'see '),
      const MfmLink(
        silent: false,
        url: 'https://example.com/wiki/Foo_(bar)',
        children: [MfmText(text: 'source')],
      ),
    ]);
  });

  test('linkifies plain URLs with square brackets completely', () {
    final nodes = processPlainFxTweetTextNodes(
      'https://example.com/search?filter[]=news',
    );

    expect(nodes, [
      const MfmUrl(url: 'https://example.com/search?filter[]=news'),
    ]);
  });

  test('keeps punctuation outside plain hashtags', () {
    final nodes = processPlainFxTweetTextNodes('#tag, and #挨拶。');

    expect(nodes, [
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/hashtag/tag',
        children: [MfmText(text: '#tag')],
      ),
      const MfmText(text: ', and '),
      const MfmLink(
        silent: false,
        url: 'https://twitter.com/hashtag/%E6%8C%A8%E6%8B%B6',
        children: [MfmText(text: '#挨拶')],
      ),
      const MfmText(text: '。'),
    ]);
  });

  test('linkifies plain URLs with an uppercase HTTP scheme', () {
    final nodes = processPlainFxTweetTextNodes('see HTTPS://example.com/path');

    expect(nodes, [
      const MfmText(text: 'see '),
      const MfmUrl(url: 'HTTPS://example.com/path'),
    ]);
  });

  test('trims sentence punctuation before a closing parenthesis', () {
    final nodes = processPlainFxTweetTextNodes(
      '(see https://example.com/path).',
    );

    expect(nodes, [
      const MfmText(text: '(see '),
      const MfmUrl(url: 'https://example.com/path'),
      const MfmText(text: ').'),
    ]);
  });

  test('linkifies plain URLs and preserves unicode emoji nodes', () {
    final nodes = processPlainFxTweetTextNodes(
      'see https://example.com/path?q=1. 😀',
    );

    expect(nodes, [
      const MfmText(text: 'see '),
      const MfmUrl(url: 'https://example.com/path?q=1'),
      const MfmText(text: '. '),
      const MfmUnicodeEmoji(emoji: '😀'),
    ]);
  });

  test('unescapes HTML entities in raw tweet text once', () {
    const tweet = FxTweet(
      text: 'A & B <tag> "quote" \'single\'',
      author: FxTweetAuthor(
        name: 'Author',
        screenName: 'author',
        avatarUrl: '',
      ),
      createdAt: null,
      lang: 'en',
      url: '',
      rawText: FxTweetRawText(
        text: 'A &amp; B &lt;tag&gt; &#34;quote&#34; &#39;single&#39;',
      ),
    );

    expect(processFxTweetTextNodes(tweet), [
      const MfmText(text: 'A & B <tag> "quote" \'single\''),
    ]);
  });

  test('ignores community note links without an HTTP scheme', () {
    const note = FxCommunityNote(
      text: 'open custom-link now',
      entities: [
        FxCommunityNoteEntity(
          fromIndex: 5,
          toIndex: 15,
          ref: FxCommunityNoteEntityRef(
            type: 'url',
            url: 'customapp://open',
            urlType: 'external',
          ),
        ),
      ],
    );

    expect(processFxCommunityNoteTextNodes(note), [
      const MfmText(text: 'open custom-link now'),
    ]);
  });

  test('accepts community note links with an uppercase HTTP scheme', () {
    const note = FxCommunityNote(
      text: 'open HTTPS link now',
      entities: [
        FxCommunityNoteEntity(
          fromIndex: 5,
          toIndex: 15,
          ref: FxCommunityNoteEntityRef(
            type: 'url',
            url: 'HTTPS://example.com/source',
            urlType: 'external',
          ),
        ),
      ],
    );

    expect(processFxCommunityNoteTextNodes(note), [
      const MfmText(text: 'open '),
      const MfmLink(
        silent: false,
        url: 'HTTPS://example.com/source',
        children: [MfmText(text: 'HTTPS link')],
      ),
      const MfmText(text: ' now'),
    ]);
  });

  test('processes community note entity links', () {
    const note = FxCommunityNote(
      text: 'read https://example.com/evidence now',
      entities: [
        FxCommunityNoteEntity(
          fromIndex: 5,
          toIndex: 33,
          ref: FxCommunityNoteEntityRef(
            type: 'url',
            url: 'https://example.com/evidence',
            urlType: 'external',
          ),
        ),
      ],
    );

    expect(processFxCommunityNoteTextNodes(note), [
      const MfmText(text: 'read '),
      const MfmLink(
        silent: false,
        url: 'https://example.com/evidence',
        children: [MfmText(text: 'https://example.com/evidence')],
      ),
      const MfmText(text: ' now'),
    ]);
  });

  test('maps media to drive files with best mp4 variant', () {
    const media = FxTweetMedia(
      type: 'video',
      url: 'https://video.twimg.com/ext_tw_video/1/pu/vid/640x360/base.mp4',
      thumbnailUrl:
          'https://pbs.twimg.com/ext_tw_video_thumb/1/pu/img/thumb.jpg',
      width: 640,
      height: 360,
      variants: [
        FxTweetMediaFormat(
          url: 'https://video.twimg.com/low.mp4',
          bitrate: 100,
          contentType: 'video/mp4',
          codec: 'avc1',
        ),
        FxTweetMediaFormat(
          url: 'https://video.twimg.com/high.mp4',
          bitrate: 1000,
          contentType: 'video/mp4',
          codec: 'avc1',
        ),
        FxTweetMediaFormat(
          url: 'https://video.twimg.com/manifest.m3u8',
          contentType: 'application/x-mpegURL',
        ),
      ],
    );
    const tweet = FxTweet(
      text: '',
      author: FxTweetAuthor(name: '', screenName: '', avatarUrl: ''),
      createdAt: null,
      lang: 'en',
      url: '',
      possiblySensitive: true,
      id: '1',
    );

    final file = fxTweetMediaToDriveFile(media, tweet, 0, 'fallback');

    expect(file.type, 'video/mp4');
    expect(file.url, 'https://video.twimg.com/high.mp4');
    expect(file.thumbnailUrl, media.thumbnailUrl);
    expect(file.isSensitive, isTrue);
    expect(file.properties.width, 640);
  });
}
