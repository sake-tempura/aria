import 'dart:convert';

import 'package:aria/util/antenna_import_export.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:misskey_dart/misskey_dart.dart';

void main() {
  final createdAt = DateTime.utc(2026);

  Antenna antenna({
    required String id,
    required String name,
    AntennaSource? src = AntennaSource.all,
    List<List<String>> keywords = const [],
    List<List<String>> excludeKeywords = const [],
  }) {
    return Antenna(
      id: id,
      createdAt: createdAt,
      name: name,
      keywords: keywords,
      excludeKeywords: excludeKeywords,
      src: src,
    );
  }

  test('export json preserves Tempura antenna fields', () {
    final exported = antennaToExportJson(
      Antenna(
        id: 'antenna-id',
        createdAt: createdAt,
        name: 'extended',
        keywords: const [
          ['foo'],
        ],
        excludeKeywords: const [
          ['bar'],
        ],
        mustExcludeKeywords: const [
          ['baz'],
        ],
        expression: 'SCORE',
        keywordMode: AntennaKeywordMode.regex,
        src: AntennaSource.usersBlackList,
        users: const ['user@example.tld'],
        caseSensitive: true,
        withReplies: true,
        withFile: true,
        localOnly: true,
        excludeBots: true,
        excludeNotesInSensitiveChannel: true,
        onlyFollowers: true,
      ),
      userListAccts: const ['member@example.tld'],
    );

    expect(exported['src'], 'users_blacklist');
    expect(exported['mustExcludeKeywords'], const [
      ['baz'],
    ]);
    expect(exported['expression'], 'SCORE');
    expect(exported['keywordMode'], 'regex');
    expect(exported['onlyFollowers'], true);
    expect(exported['userListAccts'], const ['member@example.tld']);
  });

  test('import defaults missing extension fields to literal behavior', () {
    final plan = parseAntennaImport(
      jsonEncode([
        {
          'name': 'old',
          'src': 'all',
          'keywords': [
            ['foo'],
          ],
          'excludeKeywords': <List<String>>[],
          'users': <String>[],
          'caseSensitive': false,
          'withReplies': false,
          'withFile': false,
        },
      ]),
    );

    expect(plan.skips, isEmpty);
    expect(plan.candidates, hasLength(1));
    final candidate = plan.candidates.single;
    expect(candidate.keywordMode, AntennaKeywordMode.literal);
    expect(candidate.expression, isNull);
    expect(candidate.mustExcludeKeywords, isEmpty);
    expect(candidate.onlyFollowers, false);
    final request = candidate.toCreateRequest();
    expect(request.keywordMode, AntennaKeywordMode.literal);
    expect(request.expression, isNull);
    expect(request.onlyFollowers, false);
  });

  test('list antenna import is restored as a users antenna', () {
    final plan = parseAntennaImport(
      jsonEncode([
        {
          'name': 'list antenna',
          'src': 'list',
          'keywords': [
            ['foo'],
          ],
          'excludeKeywords': <List<String>>[],
          'users': ['direct@example.tld'],
          'userListAccts': ['member@example.tld', 'remote@remote.tld'],
          'caseSensitive': false,
          'withReplies': false,
          'withFile': false,
        },
      ]),
    );

    final request = plan.candidates.single.toCreateRequest();
    expect(request.src, AntennaSource.users);
    expect(request.userListId, isNull);
    expect(request.users, ['member@example.tld', 'remote@remote.tld']);
  });

  test(
    'import skips invalid or empty antennas without dropping valid ones',
    () {
      final tooManyGroups = List.generate(33, (_) => ['foo']);
      final plan = parseAntennaImport(
        jsonEncode([
          {
            'name': 'valid',
            'src': 'all',
            'keywords': [
              ['foo'],
            ],
            'excludeKeywords': <List<String>>[],
            'users': <String>[],
            'caseSensitive': false,
            'withReplies': false,
            'withFile': false,
          },
          {
            'name': 'empty',
            'src': 'all',
            'keywords': <List<String>>[],
            'excludeKeywords': [
              [''],
            ],
            'users': <String>[],
            'caseSensitive': false,
            'withReplies': false,
            'withFile': false,
          },
          {
            'name': 'too many',
            'src': 'all',
            'keywords': tooManyGroups,
            'excludeKeywords': <List<String>>[],
            'users': <String>[],
            'caseSensitive': false,
            'withReplies': false,
            'withFile': false,
          },
          {'name': 1},
        ]),
      );

      expect(plan.candidates.map((candidate) => candidate.name), ['valid']);
      expect(plan.skips.map((skip) => skip.name), [
        'empty',
        'too many',
        '(unknown)',
      ]);
      expect(plan.skips.map((skip) => skip.reason), [
        AntennaImportSkipReason.emptyKeywords,
        AntennaImportSkipReason.keywordLimitExceeded,
        AntennaImportSkipReason.invalidShape,
      ]);
    },
  );

  test('import maps server validation errors to per-antenna skips', () async {
    final plan = parseAntennaImport(
      jsonEncode([
        {
          'name': 'bad regex',
          'src': 'all',
          'keywords': [
            ['['],
          ],
          'excludeKeywords': <List<String>>[],
          'users': <String>[],
          'caseSensitive': false,
          'withReplies': false,
          'withFile': false,
          'keywordMode': 'regex',
        },
        {
          'name': 'valid',
          'src': 'all',
          'keywords': [
            ['foo'],
          ],
          'excludeKeywords': <List<String>>[],
          'users': <String>[],
          'caseSensitive': false,
          'withReplies': false,
          'withFile': false,
        },
      ]),
    );
    final requests = <AntennasCreateRequest>[];

    final result = await importAntennas(
      plan,
      create: (request) async {
        requests.add(request);
        if (request.name == 'bad regex') {
          throw const MisskeyException(
            id: '03534a02-f779-456a-bcf2-d4e490401bfa',
            code: 'INVALID_REGEX',
            message: 'Invalid regular expression.',
          );
        }
        return antenna(id: 'created', name: request.name);
      },
    );

    expect(requests, hasLength(2));
    expect(result.imported, 1);
    expect(result.skips, hasLength(1));
    expect(result.skips.single.name, 'bad regex');
    expect(result.skips.single.reason, AntennaImportSkipReason.invalidRegex);
  });
}
