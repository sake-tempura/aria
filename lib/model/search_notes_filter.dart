import 'package:misskey_dart/misskey_dart.dart';

class SearchNotesFilter {
  const new({
    this.query = '',
    this.userId,
    this.userHost,
    this.channelId,
    this.localOnly = false,
    this.serverHost,
    this.rangeStartAt,
    this.rangeEndAt,
    this.visibility = NotesSearchVisibility.all,
    this.hasFiles = NotesSearchWithWithoutFilter.all,
    this.hasCw = NotesSearchWithWithoutFilter.all,
    this.hasReply = NotesSearchWithWithoutFilter.all,
    this.hasPoll = NotesSearchWithWithoutFilter.all,
    this.searchOperator = NotesSearchOperator.and,
    this.excludeWords = const [],
    this.advancedSyntax = false,
  });

  // ignore: unnecessary_type_name_in_constructor
  factory SearchNotesFilter.fromQueryParameters(
    Map<String, String> parameters,
  ) {
    DateTime? parseTimestamp(String key) {
      final milliseconds = int.tryParse(parameters[key] ?? '');
      return milliseconds == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(milliseconds);
    }

    T? parseEnum<T extends Enum>(List<T> values, String? name) {
      for (final value in values) {
        if (value.name == name) return value;
      }
      return null;
    }

    NotesSearchWithWithoutFilter parseTriState(String? value) {
      return switch (value) {
        'with' || 'with_' => NotesSearchWithWithoutFilter.with_,
        'without' => NotesSearchWithWithoutFilter.without,
        _ => NotesSearchWithWithoutFilter.all,
      };
    }

    final rawHost = parameters['host'];
    final excludeWords = (parameters['excludeWords'] ?? '')
        .split(RegExp(r'[,\s]+'))
        .map((word) => word.trim())
        .where((word) => word.isNotEmpty)
        .toList();

    return SearchNotesFilter(
      query: parameters['q'] ?? parameters['query'] ?? '',
      userId: parameters['userId'],
      userHost: parameters['userHost'],
      channelId: parameters['channelId'],
      localOnly:
          rawHost == 'local' ||
          rawHost == '.' ||
          parameters['localOnly'] == 'true',
      serverHost: switch (rawHost) {
        null || '' || 'local' || '.' => null,
        final host => host,
      },
      rangeStartAt: parseTimestamp('rangeStartAt'),
      rangeEndAt: parseTimestamp('rangeEndAt'),
      visibility:
          parseEnum(NotesSearchVisibility.values, parameters['visibility']) ??
          NotesSearchVisibility.all,
      hasFiles: parseTriState(parameters['hasFiles']),
      hasCw: parseTriState(parameters['hasCw']),
      hasReply: parseTriState(parameters['hasReply']),
      hasPoll: parseTriState(parameters['hasPoll']),
      searchOperator:
          parseEnum(NotesSearchOperator.values, parameters['searchOperator']) ??
          NotesSearchOperator.and,
      excludeWords: excludeWords,
      advancedSyntax: parameters['advancedSyntax'] == 'true',
    );
  }

  final String query;
  final String? userId;
  final String? userHost;
  final String? channelId;
  final bool localOnly;
  final String? serverHost;
  final DateTime? rangeStartAt;
  final DateTime? rangeEndAt;
  final NotesSearchVisibility visibility;
  final NotesSearchWithWithoutFilter hasFiles;
  final NotesSearchWithWithoutFilter hasCw;
  final NotesSearchWithWithoutFilter hasReply;
  final NotesSearchWithWithoutFilter hasPoll;
  final NotesSearchOperator searchOperator;
  final List<String> excludeWords;
  final bool advancedSyntax;

  SearchNotesFilter copyWith({
    String? query,
    String? userId,
    String? userHost,
    String? channelId,
    bool? localOnly,
    String? serverHost,
    DateTime? rangeStartAt,
    DateTime? rangeEndAt,
    NotesSearchVisibility? visibility,
    NotesSearchWithWithoutFilter? hasFiles,
    NotesSearchWithWithoutFilter? hasCw,
    NotesSearchWithWithoutFilter? hasReply,
    NotesSearchWithWithoutFilter? hasPoll,
    NotesSearchOperator? searchOperator,
    List<String>? excludeWords,
    bool? advancedSyntax,
  }) {
    return SearchNotesFilter(
      query: query ?? this.query,
      userId: userId ?? this.userId,
      userHost: userHost ?? this.userHost,
      channelId: channelId ?? this.channelId,
      localOnly: localOnly ?? this.localOnly,
      serverHost: serverHost ?? this.serverHost,
      rangeStartAt: rangeStartAt ?? this.rangeStartAt,
      rangeEndAt: rangeEndAt ?? this.rangeEndAt,
      visibility: visibility ?? this.visibility,
      hasFiles: hasFiles ?? this.hasFiles,
      hasCw: hasCw ?? this.hasCw,
      hasReply: hasReply ?? this.hasReply,
      hasPoll: hasPoll ?? this.hasPoll,
      searchOperator: searchOperator ?? this.searchOperator,
      excludeWords: excludeWords ?? this.excludeWords,
      advancedSyntax: advancedSyntax ?? this.advancedSyntax,
    );
  }

  static String _triStateName(NotesSearchWithWithoutFilter value) {
    return value == NotesSearchWithWithoutFilter.with_ ? 'with' : value.name;
  }

  Map<String, String> toQueryParameters() {
    return {
      if (query.isNotEmpty) 'q': query,
      'userId': ?userId,
      'userHost': ?userHost,
      'channelId': ?channelId,
      if (serverHost?.isNotEmpty ?? false) 'host': serverHost!,
      if ((serverHost == null || serverHost!.isEmpty) && localOnly)
        'host': 'local',
      if (rangeStartAt != null)
        'rangeStartAt': '${rangeStartAt!.millisecondsSinceEpoch}',
      if (rangeEndAt != null)
        'rangeEndAt': '${rangeEndAt!.millisecondsSinceEpoch}',
      if (visibility != NotesSearchVisibility.all)
        'visibility': visibility.name,
      if (hasFiles != NotesSearchWithWithoutFilter.all)
        'hasFiles': _triStateName(hasFiles),
      if (hasCw != NotesSearchWithWithoutFilter.all)
        'hasCw': _triStateName(hasCw),
      if (hasReply != NotesSearchWithWithoutFilter.all)
        'hasReply': _triStateName(hasReply),
      if (hasPoll != NotesSearchWithWithoutFilter.all)
        'hasPoll': _triStateName(hasPoll),
      if (searchOperator != NotesSearchOperator.and)
        'searchOperator': searchOperator.name,
      if (excludeWords.isNotEmpty) 'excludeWords': excludeWords.join(' '),
      if (advancedSyntax) 'advancedSyntax': 'true',
    };
  }
}
