import 'package:aria/model/search_notes_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  test('serializes and parses Tempura advanced search URL state', () {
    final start = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    final end = DateTime.fromMillisecondsSinceEpoch(1700003600000);
    final filter = SearchNotesFilter(
      query: 'tempura test',
      userId: 'user-id',
      channelId: 'channel-id',
      localOnly: true,
      rangeStartAt: start,
      rangeEndAt: end,
      visibility: NotesSearchVisibility.home,
      hasFiles: NotesSearchWithWithoutFilter.with_,
      hasCw: NotesSearchWithWithoutFilter.without,
      searchOperator: NotesSearchOperator.or,
      excludeWords: const ['bad', 'word'],
      advancedSyntax: true,
    );

    final parameters = filter.toQueryParameters();
    expect(parameters['q'], 'tempura test');
    expect(parameters['host'], 'local');
    expect(parameters['hasFiles'], 'with');
    expect(parameters['hasCw'], 'without');
    expect(parameters['rangeStartAt'], '1700000000000');

    final parsed = SearchNotesFilter.fromQueryParameters(parameters);
    expect(parsed.query, filter.query);
    expect(parsed.userId, filter.userId);
    expect(parsed.channelId, filter.channelId);
    expect(parsed.localOnly, isTrue);
    expect(parsed.rangeStartAt, start);
    expect(parsed.rangeEndAt, end);
    expect(parsed.visibility, NotesSearchVisibility.home);
    expect(parsed.hasFiles, NotesSearchWithWithoutFilter.with_);
    expect(parsed.hasCw, NotesSearchWithWithoutFilter.without);
    expect(parsed.searchOperator, NotesSearchOperator.or);
    expect(parsed.excludeWords, ['bad', 'word']);
    expect(parsed.advancedSyntax, isTrue);

    const remoteFilter = SearchNotesFilter(serverHost: 'remote.example');
    final remoteParameters = remoteFilter.toQueryParameters();
    expect(remoteParameters['host'], 'remote.example');
    final parsedRemote = SearchNotesFilter.fromQueryParameters(
      remoteParameters,
    );
    expect(parsedRemote.serverHost, 'remote.example');
    expect(parsedRemote.localOnly, isFalse);
  });
}
