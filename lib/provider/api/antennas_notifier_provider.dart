import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import 'misskey_provider.dart';

part 'antennas_notifier_provider.g.dart';

@riverpod
class AntennasNotifier extends _$AntennasNotifier {
  @override
  FutureOr<List<Antenna>> build(Account account) async {
    final response = await _misskey.antennas.list();
    return response.toList();
  }

  Misskey get _misskey => ref.read(misskeyProvider(account));

  Future<void> create({
    required String name,
    AntennaSource? src,
    String? userListId,
    List<List<String>>? keywords,
    List<List<String>>? excludeKeywords,
    List<List<String>>? mustExcludeKeywords,
    String? expression,
    AntennaKeywordMode? keywordMode,
    bool? onlyFollowers,
    List<String>? users,
    bool? caseSensitive,
    bool? withReplies,
    bool? withFile,
    bool? notify,
    bool? localOnly,
    bool? excludeBots,
    bool? excludeNotesInSensitiveChannel,
  }) async {
    final antenna = await _misskey.antennas.create(
      AntennasCreateRequest(
        name: name,
        src: src ?? AntennaSource.all,
        userListId: userListId,
        keywords: keywords ?? [],
        excludeKeywords: excludeKeywords ?? [],
        mustExcludeKeywords: mustExcludeKeywords,
        expression: expression,
        keywordMode: keywordMode,
        onlyFollowers: onlyFollowers,
        users: users ?? [],
        caseSensitive: caseSensitive ?? false,
        withReplies: withReplies ?? false,
        withFile: withFile ?? false,
        notify: notify ?? false,
        localOnly: localOnly,
        excludeBots: excludeBots,
        excludeNotesInSensitiveChannel: excludeNotesInSensitiveChannel,
      ),
    );
    state = AsyncValue.data([antenna, ...?state.value]);
  }

  Future<void> updateAntenna(
    Antenna antenna, {
    String? name,
    AntennaSource? src,
    String? userListId,
    List<List<String>>? keywords,
    List<List<String>>? excludeKeywords,
    List<List<String>>? mustExcludeKeywords,
    String? expression,
    bool expressionIsExplicit = false,
    AntennaKeywordMode? keywordMode,
    bool? onlyFollowers,
    List<String>? users,
    bool? caseSensitive,
    bool? withReplies,
    bool? withFile,
    bool? localOnly,
    bool? excludeBots,
    bool? excludeNotesInSensitiveChannel,
  }) async {
    final effectiveExpression = expressionIsExplicit
        ? expression
        : expression ?? antenna.expression;
    final request = AntennasUpdateRequest(
      antennaId: antenna.id,
      name: name ?? antenna.name,
      src: src ?? antenna.src ?? AntennaSource.all,
      userListId: userListId ?? antenna.userListId,
      keywords: keywords ?? antenna.keywords,
      excludeKeywords: excludeKeywords ?? antenna.excludeKeywords,
      mustExcludeKeywords: mustExcludeKeywords ?? antenna.mustExcludeKeywords,
      expression: effectiveExpression,
      keywordMode: keywordMode ?? antenna.keywordMode,
      onlyFollowers: onlyFollowers ?? antenna.onlyFollowers,
      users: users ?? antenna.users,
      caseSensitive: caseSensitive ?? antenna.caseSensitive ?? false,
      withReplies: withReplies ?? antenna.withReplies ?? false,
      withFile: withFile ?? antenna.withFile ?? false,
      notify: antenna.notify ?? false,
      localOnly: localOnly ?? antenna.localOnly ?? false,
      excludeBots: excludeBots ?? antenna.excludeBots ?? false,
      excludeNotesInSensitiveChannel:
          excludeNotesInSensitiveChannel ??
          antenna.excludeNotesInSensitiveChannel ??
          false,
    );
    if (expressionIsExplicit &&
        expression == null &&
        antenna.expression != null) {
      await _misskey.apiService.post<void>('antennas/update', {
        ...request.toJson(),
        'expression': null,
      });
    } else {
      await _misskey.antennas.update(request);
    }
    state = AsyncValue.data([
      ...?state.value?.map(
        (e) => e.id == antenna.id
            ? e.copyWith(
                name: name ?? antenna.name,
                src: src ?? antenna.src ?? AntennaSource.all,
                userListId: userListId ?? antenna.userListId,
                keywords: keywords ?? antenna.keywords,
                excludeKeywords: excludeKeywords ?? antenna.excludeKeywords,
                mustExcludeKeywords:
                    mustExcludeKeywords ?? antenna.mustExcludeKeywords,
                expression: effectiveExpression,
                keywordMode: keywordMode ?? antenna.keywordMode,
                onlyFollowers: onlyFollowers ?? antenna.onlyFollowers,
                users: users ?? antenna.users,
                caseSensitive: caseSensitive ?? antenna.caseSensitive,
                withReplies: withReplies ?? antenna.withReplies,
                withFile: withFile ?? antenna.withFile,
                localOnly: localOnly ?? antenna.localOnly,
                excludeBots: excludeBots ?? antenna.excludeBots,
                excludeNotesInSensitiveChannel:
                    excludeNotesInSensitiveChannel ??
                    antenna.excludeNotesInSensitiveChannel,
              )
            : e,
      ),
    ]);
  }

  Future<void> delete(String antennaId) async {
    await _misskey.antennas.delete(AntennasDeleteRequest(antennaId: antennaId));
    state = AsyncValue.data([
      ...?state.value?.where((antenna) => antenna.id != antennaId),
    ]);
  }

  Future<void> addUser(Antenna antenna, String acct) async {
    final antennaId = antenna.id;
    final users = [...antenna.users, acct];
    await _misskey.antennas.update(
      AntennasUpdateRequest(
        antennaId: antennaId,
        name: antenna.name,
        src: antenna.src ?? AntennaSource.users,
        userListId: antenna.userListId,
        keywords: antenna.keywords,
        excludeKeywords: antenna.excludeKeywords,
        mustExcludeKeywords: antenna.mustExcludeKeywords,
        expression: antenna.expression,
        keywordMode: antenna.keywordMode,
        onlyFollowers: antenna.onlyFollowers,
        users: users,
        caseSensitive: antenna.caseSensitive ?? false,
        withReplies: antenna.withReplies ?? false,
        withFile: antenna.withFile ?? false,
        notify: antenna.notify ?? false,
        localOnly: antenna.localOnly ?? false,
        excludeBots: antenna.excludeBots ?? false,
        excludeNotesInSensitiveChannel:
            antenna.excludeNotesInSensitiveChannel ?? false,
      ),
    );
    state = AsyncValue.data([
      ...?state.value?.map(
        (antenna) =>
            antenna.id == antennaId ? antenna.copyWith(users: users) : antenna,
      ),
    ]);
  }

  Future<void> removeUser(Antenna antenna, String acct) async {
    final antennaId = antenna.id;
    final users = antenna.users.where((user) => user != acct).toList();
    await _misskey.antennas.update(
      AntennasUpdateRequest(
        antennaId: antennaId,
        name: antenna.name,
        src: antenna.src ?? AntennaSource.users,
        userListId: antenna.userListId,
        keywords: antenna.keywords,
        excludeKeywords: antenna.excludeKeywords,
        mustExcludeKeywords: antenna.mustExcludeKeywords,
        expression: antenna.expression,
        keywordMode: antenna.keywordMode,
        onlyFollowers: antenna.onlyFollowers,
        users: users,
        caseSensitive: antenna.caseSensitive ?? false,
        withReplies: antenna.withReplies ?? false,
        withFile: antenna.withFile ?? false,
        notify: antenna.notify ?? false,
        localOnly: antenna.localOnly ?? false,
        excludeBots: antenna.excludeBots ?? false,
        excludeNotesInSensitiveChannel:
            antenna.excludeNotesInSensitiveChannel ?? false,
      ),
    );
    state = AsyncValue.data([
      ...?state.value?.map(
        (antenna) =>
            antenna.id == antennaId ? antenna.copyWith(users: users) : antenna,
      ),
    ]);
  }
}
