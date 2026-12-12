import 'package:aria/extension/note_visibility_extension.dart';
import 'package:aria/util/custom_timeline_filter.dart';
import 'package:aria/util/media_proxy.dart';
import 'package:aria/util/tempura_background_image.dart';
import 'package:aria/view/widget/misskey_server_background.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../test_util/dummy_note.dart';

void main() {
  test('effective visibility decomposes public_non_ltl', () {
    final note = dummyNote.copyWith(
      visibility: NoteVisibility.public,
      dontShowOnLtl: true,
    );
    expect(note.effectiveVisibility, NoteVisibility.publicNonLtl);
  });

  test('semi-public visibility is narrower than public', () {
    expect(
      NoteVisibility.min(NoteVisibility.publicNonLtl, NoteVisibility.public),
      NoteVisibility.publicNonLtl,
    );
    expect(
      NoteVisibility.min(NoteVisibility.home, NoteVisibility.publicNonLtl),
      NoteVisibility.home,
    );
  });

  test('custom timeline filters visibility and keywords', () {
    final note = dummyNote.copyWith(
      text: 'hello tempura',
      visibility: NoteVisibility.public,
      dontShowOnLtl: true,
    );
    const request = NotesCustomTimelineRequest(
      includeKeywords: ['tempura'],
      visibilityFilter: CustomTimelineVisibilityFilter.publicNonLtl,
    );
    expect(matchesCustomTimelineRequest(note, request), isTrue);
    expect(
      matchesCustomTimelineRequest(
        note.copyWith(dontShowOnLtl: false),
        request,
      ),
      isFalse,
    );
    expect(
      matchesCustomTimelineRequest(note.copyWith(text: 'unrelated'), request),
      isFalse,
    );
  });

  test('custom timeline sensitive media is not a hard filter', () {
    final sensitiveFile = DriveFile(
      id: 'file',
      createdAt: DateTime(0),
      name: 'image.png',
      type: 'image/png',
      md5: '',
      size: 1,
      isSensitive: true,
      properties: const DriveFileProperties(),
      url: 'https://example.com/image.png',
    );
    final note = dummyNote.copyWith(
      fileIds: [sensitiveFile.id],
      files: [sensitiveFile],
    );

    expect(
      matchesCustomTimelineRequest(note, const NotesCustomTimelineRequest()),
      isTrue,
    );
  });

  test('tempura background images prefer the array and fall back cleanly', () {
    final selected = tempuraBackgroundImageUrl({
      'backgroundImageUrls': [
        {'url': 'https://example.com/a.webp'},
        {'url': 'https://example.com/b.webp'},
      ],
      'backgroundImageUrl': 'https://example.com/legacy.webp',
    });

    expect(
      selected,
      isIn(['https://example.com/a.webp', 'https://example.com/b.webp']),
    );
    expect(
      tempuraBackgroundImageUrl({
        'backgroundImageUrls': [
          {'url': ''},
          42,
        ],
        'backgroundImageUrl': 'https://example.com/legacy.webp',
      }),
      'https://example.com/legacy.webp',
    );
  });

  test('misskey server input keeps scheme and port for direct meta lookup', () {
    final parsed = parseMisskeyServerInput('http://misskey.local:61812/foo');

    expect(parsed?.host, 'misskey.local:61812');
    expect(parsed?.serverUrl.toString(), 'http://misskey.local:61812');
    expect(
      resolveServerImageUrl('/static/background.webp', parsed!.serverUrl),
      'http://misskey.local:61812/static/background.webp',
    );
    expect(parseMisskeyServerInput('   '), isNull);
  });

  test('client media proxy validation', () {
    expect(
      normalizeClientMediaProxyUrl('https://proxy.example.com/')?.toString(),
      'https://proxy.example.com',
    );
    expect(
      normalizeClientMediaProxyUrl('https://user@proxy.example.com'),
      isNull,
    );
    expect(
      normalizeClientMediaProxyUrl('https://proxy.example.com/?a=b'),
      isNull,
    );
    expect(normalizeClientMediaProxyUrl('ftp://proxy.example.com'), isNull);
  });
}
