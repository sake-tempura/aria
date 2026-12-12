import 'package:collection/collection.dart';
import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import 'endpoints_notifier_provider.dart';
import 'misskey_provider.dart';

part 'tempura_mutes_notifier_provider.g.dart';

@riverpod
class QuoteMutesNotifier extends _$QuoteMutesNotifier {
  @override
  Stream<PaginationState<QuoteMute>> build(Account account) async* {
    final response = await _fetch();
    yield PaginationState.fromIterable(response);
  }

  Misskey get _misskey => ref.read(misskeyProvider(account));

  Future<Iterable<QuoteMute>> _fetch({String? untilId}) async {
    final items = await _misskey.quoteMute.list(
      QuoteMuteListRequest(untilId: untilId),
    );
    if (untilId != null) {
      return items.where((item) => item.id.compareTo(untilId) < 0);
    }
    return items;
  }

  Future<void> loadMore({bool skipError = false}) async {
    if (!ref.mounted || state.isLoading || (state.hasError && !skipError)) {
      return;
    }
    final value = skipError ? state.value : await future;
    if (!ref.mounted) {
      return;
    }
    if (value?.isLastLoaded ?? false) return;
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(() async {
      final response = await _fetch(untilId: value?.items.lastOrNull?.id);
      return PaginationState(
        items: [...?value?.items, ...response],
        isLastLoaded: response.isEmpty,
      );
    });
    if (!ref.mounted) {
      return;
    }
    state = next;
  }

  Future<void> create(String userId, {DateTime? expiresAt}) async {
    final misskey = ref.read(misskeyProvider(account));
    await misskey.quoteMute.create(
      QuoteMuteCreateRequest(userId: userId, expiresAt: expiresAt),
    );
  }

  Future<void> deleteByUserId(String userId) async {
    final misskey = ref.read(misskeyProvider(account));
    String? untilId;
    while (true) {
      final items = await misskey.quoteMute.list(
        QuoteMuteListRequest(untilId: untilId, limit: 100),
      );
      final item = items.firstWhereOrNull((item) => item.muteeId == userId);
      if (item != null) {
        await misskey.quoteMute.delete(QuoteMuteDeleteRequest(userId: userId));
        return;
      }
      if (items.length < 100) return;
      untilId = items.lastOrNull?.id;
      if (untilId == null) return;
    }
  }

  Future<void> delete(String userId) async {
    await _misskey.quoteMute.delete(QuoteMuteDeleteRequest(userId: userId));
    final value = state.value;
    if (value != null) {
      state = AsyncValue.data(
        value.copyWith(
          items: value.items.where((item) => item.muteeId != userId).toList(),
        ),
      );
    }
  }
}

@riverpod
class AvatarDecorationMutingsNotifier
    extends _$AvatarDecorationMutingsNotifier {
  @override
  Stream<PaginationState<AvatarDecorationMuting>> build(
    Account account,
  ) async* {
    final response = await _fetch();
    yield PaginationState.fromIterable(response);
  }

  Misskey get _misskey => ref.read(misskeyProvider(account));

  Future<Iterable<AvatarDecorationMuting>> _fetch({String? untilId}) async {
    final items = await _misskey.avatarDecorationMuting.list(
      AvatarDecorationMutingListRequest(untilId: untilId),
    );
    if (untilId != null) {
      return items.where((item) => item.id.compareTo(untilId) < 0);
    }
    return items;
  }

  Future<void> loadMore({bool skipError = false}) async {
    if (state.isLoading || (state.hasError && !skipError)) return;
    final value = skipError ? state.value : await future;
    if (value?.isLastLoaded ?? false) return;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final response = await _fetch(untilId: value?.items.lastOrNull?.id);
      return PaginationState(
        items: [...?value?.items, ...response],
        isLastLoaded: response.isEmpty,
      );
    });
  }

  Future<void> create(String userId, {DateTime? expiresAt}) async {
    final misskey = ref.read(misskeyProvider(account));
    await misskey.avatarDecorationMuting.create(
      AvatarDecorationMutingCreateRequest(userId: userId, expiresAt: expiresAt),
    );
  }

  Future<void> deleteByUserId(String userId) async {
    final misskey = ref.read(misskeyProvider(account));
    String? untilId;
    while (true) {
      final items = await misskey.avatarDecorationMuting.list(
        AvatarDecorationMutingListRequest(untilId: untilId, limit: 100),
      );
      final item = items.firstWhereOrNull((item) => item.muteeId == userId);
      if (item != null) {
        await misskey.avatarDecorationMuting.delete(
          AvatarDecorationMutingDeleteRequest(userId: userId),
        );
        return;
      }
      if (items.length < 100) return;
      untilId = items.lastOrNull?.id;
      if (untilId == null) return;
    }
  }

  Future<void> delete(String userId) async {
    await _misskey.avatarDecorationMuting.delete(
      AvatarDecorationMutingDeleteRequest(userId: userId),
    );
    final value = state.value;
    if (value != null) {
      state = AsyncValue.data(
        value.copyWith(
          items: value.items.where((item) => item.muteeId != userId).toList(),
        ),
      );
    }
  }
}

@riverpod
Future<Set<String>> avatarDecorationMutedUserIds(
  Ref ref,
  Account account,
) async {
  final endpoints = await ref.watch(
    endpointsNotifierProvider(account.host).future,
  );
  if (!endpoints.contains('avatar-decoration-muting/list')) {
    return {};
  }
  final muted = <String>{};
  String? untilId;
  while (true) {
    final items = await ref
        .read(misskeyProvider(account))
        .avatarDecorationMuting
        .list(AvatarDecorationMutingListRequest(untilId: untilId, limit: 100));
    muted.addAll(items.map((item) => item.muteeId));
    if (items.length < 100) break;
    untilId = items.lastOrNull?.id;
    if (untilId == null) break;
  }
  return muted;
}
