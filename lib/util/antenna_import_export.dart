import 'dart:convert';

import 'package:misskey_dart/misskey_dart.dart';

const antennaKeywordGroupLimit = 32;
const antennaKeywordsPerGroupLimit = 32;
const antennaPatternMaxLength = 512;

enum AntennaImportSkipReason {
  invalidShape,
  emptyKeywords,
  keywordLimitExceeded,
  invalidRegex,
  createFailed,
}

class AntennaImportSkip {
  const new({required this.name, required this.reason});

  final String name;
  final AntennaImportSkipReason reason;
}

class AntennaImportCandidate {
  const new({
    required this.name,
    required this.src,
    required this.keywords,
    required this.excludeKeywords,
    required this.users,
    required this.caseSensitive,
    required this.withReplies,
    required this.withFile,
    this.mustExcludeKeywords = const [],
    this.expression,
    this.keywordMode = AntennaKeywordMode.literal,
    this.localOnly = false,
    this.excludeBots = false,
    this.excludeNotesInSensitiveChannel = false,
    this.onlyFollowers = false,
    this.userListAccts,
  });

  final String name;
  final AntennaSource src;
  final List<List<String>> keywords;
  final List<List<String>> excludeKeywords;
  final List<List<String>> mustExcludeKeywords;
  final String? expression;
  final AntennaKeywordMode keywordMode;
  final List<String> users;
  final bool caseSensitive;
  final bool localOnly;
  final bool excludeBots;
  final bool withReplies;
  final bool withFile;
  final bool excludeNotesInSensitiveChannel;
  final bool onlyFollowers;
  final List<String>? userListAccts;

  AntennasCreateRequest toCreateRequest() {
    final effectiveUsers =
        (src == AntennaSource.list && userListAccts != null
                ? userListAccts!
                : users)
            .where((user) => user.isNotEmpty)
            .toList();
    return AntennasCreateRequest(
      name: name,
      src: src == AntennaSource.list ? AntennaSource.users : src,
      keywords: keywords,
      excludeKeywords: excludeKeywords,
      mustExcludeKeywords: mustExcludeKeywords,
      expression: expression,
      keywordMode: keywordMode,
      users: effectiveUsers,
      caseSensitive: caseSensitive,
      withReplies: withReplies,
      withFile: withFile,
      localOnly: localOnly,
      excludeBots: excludeBots,
      excludeNotesInSensitiveChannel: excludeNotesInSensitiveChannel,
      onlyFollowers: onlyFollowers,
    );
  }
}

class AntennaImportPlan {
  const new({required this.candidates, required this.skips});

  final List<AntennaImportCandidate> candidates;
  final List<AntennaImportSkip> skips;
}

class AntennaImportResult {
  const new({required this.imported, required this.skips});

  final int imported;
  final List<AntennaImportSkip> skips;
}

String antennaSourceToJson(AntennaSource? src) {
  return switch (src) {
    AntennaSource.home => 'home',
    AntennaSource.users => 'users',
    AntennaSource.list => 'list',
    AntennaSource.usersBlackList => 'users_blacklist',
    AntennaSource.all || null => 'all',
  };
}

Map<String, Object?> antennaToExportJson(
  Antenna antenna, {
  List<String>? userListAccts,
}) {
  return {
    'name': antenna.name,
    'src': antennaSourceToJson(antenna.src),
    'keywords': antenna.keywords,
    'excludeKeywords': antenna.excludeKeywords,
    'mustExcludeKeywords': antenna.mustExcludeKeywords,
    'expression': antenna.expression,
    'keywordMode': antenna.keywordMode?.name,
    'users': antenna.users,
    'userListAccts': userListAccts,
    'caseSensitive': antenna.caseSensitive ?? false,
    'localOnly': antenna.localOnly ?? false,
    'excludeBots': antenna.excludeBots ?? false,
    'withReplies': antenna.withReplies ?? false,
    'withFile': antenna.withFile ?? false,
    'excludeNotesInSensitiveChannel':
        antenna.excludeNotesInSensitiveChannel ?? false,
    'onlyFollowers': antenna.onlyFollowers ?? false,
  };
}

Future<String> exportAntennasJson(
  Misskey misskey,
  List<Antenna> antennas,
  String localHost,
) async {
  final exported = <Map<String, Object?>>[];
  for (final antenna in antennas) {
    List<String>? userListAccts;
    if (antenna.src == AntennaSource.list && antenna.userListId != null) {
      final list = await misskey.users.list.show(
        UsersListsShowRequest(listId: antenna.userListId!),
      );
      if (list.userIds.isEmpty) {
        userListAccts = [];
      } else {
        final users = await misskey.users.showByIds(
          UsersShowByIdsRequest(userIds: list.userIds),
        );
        final usersById = {for (final user in users) user.id: user};
        userListAccts = list.userIds
            .map((userId) => usersById[userId])
            .nonNulls
            .map((user) => '${user.username}@${user.host ?? localHost}')
            .toList();
      }
    }
    exported.add(antennaToExportJson(antenna, userListAccts: userListAccts));
  }
  return jsonEncode(exported);
}

List<List<String>>? _stringGroups(Object? value) {
  if (value is! List) return null;
  final groups = <List<String>>[];
  for (final group in value) {
    if (group is! List || group.any((keyword) => keyword is! String)) {
      return null;
    }
    groups.add(group.cast<String>());
  }
  return groups;
}

List<String>? _stringList(Object? value) {
  if (value is! List || value.any((item) => item is! String)) return null;
  return value.cast<String>();
}

bool? _optionalBool(Object? value) {
  if (value == null) return false;
  if (value is bool) return value;
  return null;
}

AntennaImportCandidate? _parseCandidate(Map<String, dynamic> json) {
  final name = json['name'];
  final src = switch (json['src']) {
    'home' => AntennaSource.home,
    'all' => AntennaSource.all,
    'users' => AntennaSource.users,
    'list' => AntennaSource.list,
    'users_blacklist' => AntennaSource.usersBlackList,
    _ => null,
  };
  final keywords = _stringGroups(json['keywords']);
  final excludeKeywords = _stringGroups(json['excludeKeywords']);
  final mustExcludeKeywords = json.containsKey('mustExcludeKeywords')
      ? _stringGroups(json['mustExcludeKeywords'])
      : const <List<String>>[];
  final users = _stringList(json['users']);
  final userListAcctsValue = json['userListAccts'];
  final userListAccts = userListAcctsValue == null
      ? null
      : _stringList(userListAcctsValue);
  final expression = json['expression'];
  final keywordMode = switch (json['keywordMode']) {
    null => AntennaKeywordMode.literal,
    'literal' => AntennaKeywordMode.literal,
    'regex' => AntennaKeywordMode.regex,
    _ => null,
  };
  final localOnly = _optionalBool(json['localOnly']);
  final excludeBots = _optionalBool(json['excludeBots']);
  final excludeNotesInSensitiveChannel = _optionalBool(
    json['excludeNotesInSensitiveChannel'],
  );
  final onlyFollowers = _optionalBool(json['onlyFollowers']);
  if (name is! String ||
      name.isEmpty ||
      name.length > 100 ||
      src == null ||
      keywords == null ||
      excludeKeywords == null ||
      mustExcludeKeywords == null ||
      users == null ||
      json['caseSensitive'] is! bool ||
      json['withReplies'] is! bool ||
      json['withFile'] is! bool ||
      (expression != null && expression is! String) ||
      keywordMode == null ||
      (userListAcctsValue != null && userListAccts == null) ||
      localOnly == null ||
      excludeBots == null ||
      excludeNotesInSensitiveChannel == null ||
      onlyFollowers == null) {
    return null;
  }
  return AntennaImportCandidate(
    name: name,
    src: src,
    keywords: keywords,
    excludeKeywords: excludeKeywords,
    mustExcludeKeywords: mustExcludeKeywords,
    expression: expression as String?,
    keywordMode: keywordMode,
    users: users,
    caseSensitive: json['caseSensitive'] as bool,
    withReplies: json['withReplies'] as bool,
    withFile: json['withFile'] as bool,
    localOnly: localOnly,
    excludeBots: excludeBots,
    excludeNotesInSensitiveChannel: excludeNotesInSensitiveChannel,
    onlyFollowers: onlyFollowers,
    userListAccts: userListAccts,
  );
}

bool _hasKeywords(List<List<String>> keywords) {
  return keywords.any((group) => group.any((keyword) => keyword.isNotEmpty));
}

List<List<List<String>>> _activeKeywordGroups(
  AntennaImportCandidate candidate,
) {
  return [
    candidate.keywords,
    candidate.excludeKeywords,
    if (candidate.expression == 'SCORE') candidate.mustExcludeKeywords,
  ];
}

bool _exceedsKeywordLimit(List<List<List<String>>> keywordGroups) {
  for (final groups in keywordGroups) {
    if (groups.length > antennaKeywordGroupLimit) return true;
    for (final group in groups) {
      if (group.length > antennaKeywordsPerGroupLimit) return true;
      if (group.any((pattern) => pattern.length > antennaPatternMaxLength)) {
        return true;
      }
    }
  }
  return false;
}

AntennaImportPlan parseAntennaImport(String text) {
  final decoded = jsonDecode(text);
  if (decoded is! List) {
    throw const FormatException('Antenna import data must be a JSON array');
  }
  final candidates = <AntennaImportCandidate>[];
  final skips = <AntennaImportSkip>[];
  for (final item in decoded) {
    final rawName = item is Map ? item['name'] : null;
    final name = rawName is String ? rawName : '(unknown)';
    if (item is! Map<String, dynamic>) {
      skips.add(
        AntennaImportSkip(
          name: name,
          reason: AntennaImportSkipReason.invalidShape,
        ),
      );
      continue;
    }
    final candidate = _parseCandidate(item);
    if (candidate == null) {
      skips.add(
        AntennaImportSkip(
          name: name,
          reason: AntennaImportSkipReason.invalidShape,
        ),
      );
      continue;
    }
    if (!_hasKeywords(candidate.keywords) &&
        !_hasKeywords(candidate.excludeKeywords)) {
      skips.add(
        AntennaImportSkip(
          name: candidate.name,
          reason: AntennaImportSkipReason.emptyKeywords,
        ),
      );
      continue;
    }
    final keywordGroups = _activeKeywordGroups(candidate);
    if (_exceedsKeywordLimit(keywordGroups)) {
      skips.add(
        AntennaImportSkip(
          name: candidate.name,
          reason: AntennaImportSkipReason.keywordLimitExceeded,
        ),
      );
      continue;
    }
    candidates.add(candidate);
  }
  return AntennaImportPlan(candidates: candidates, skips: skips);
}

AntennaImportSkipReason _createFailureReason(Object error) {
  if (error is MisskeyException) {
    return switch (error.code) {
      'EMPTY_KEYWORD' => AntennaImportSkipReason.emptyKeywords,
      'KEYWORD_LIMIT_EXCEEDED' => AntennaImportSkipReason.keywordLimitExceeded,
      'INVALID_REGEX' => AntennaImportSkipReason.invalidRegex,
      _ => AntennaImportSkipReason.createFailed,
    };
  }
  return AntennaImportSkipReason.createFailed;
}

Future<AntennaImportResult> importAntennas(
  AntennaImportPlan plan, {
  required Future<Antenna> Function(AntennasCreateRequest request) create,
}) async {
  var imported = 0;
  final skips = [...plan.skips];
  for (final candidate in plan.candidates) {
    try {
      await create(candidate.toCreateRequest());
      imported++;
    } catch (error) {
      skips.add(
        AntennaImportSkip(
          name: candidate.name,
          reason: _createFailureReason(error),
        ),
      );
    }
  }
  return AntennaImportResult(imported: imported, skips: skips);
}
