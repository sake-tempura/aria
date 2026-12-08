import 'package:aria/extension/note_visibility_extension.dart';
import 'package:aria/util/custom_timeline_filter.dart';
import 'package:aria/util/media_proxy.dart';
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
