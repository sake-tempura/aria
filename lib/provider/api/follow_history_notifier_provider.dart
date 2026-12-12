import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import 'misskey_provider.dart';

part 'follow_history_notifier_provider.g.dart';

@riverpod
class FollowHistoryNotifier extends _$FollowHistoryNotifier {
  @override
  Stream<PaginationState<FollowingHistoryResponse>> build(
    Account account, {
    FollowHistoryType? type,
  }) async* {
    _untilId = null;
    final items = await _fetch();
    yield PaginationState(items: items.toList(), isLastLoaded: items.isEmpty);
  }

  String? _untilId;

  Future<Iterable<FollowingHistoryResponse>> _fetch() async {
    final untilId = _untilId;
    final items = await ref
        .read(misskeyProvider(account))
        .following
        .history(
          FollowingHistoryRequest(type: type, untilId: untilId, limit: 50),
        );
    _untilId = items.lastOrNull?.id;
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
      final items = await _fetch();
      return PaginationState(
        items: [...?value?.items, ...items],
        isLastLoaded: items.isEmpty,
      );
    });
    if (!ref.mounted) {
      return;
    }
    state = next;
  }
}

@riverpod
class FollowRequestHistoryNotifier extends _$FollowRequestHistoryNotifier {
  @override
  Stream<PaginationState<FollowingRequestsHistoryResponse>> build(
    Account account, {
    FollowRequestHistoryType? type,
  }) async* {
    _untilId = null;
    final items = await _fetch();
    yield PaginationState(items: items.toList(), isLastLoaded: items.isEmpty);
  }

  String? _untilId;

  Future<Iterable<FollowingRequestsHistoryResponse>> _fetch() async {
    final untilId = _untilId;
    final items = await ref
        .read(misskeyProvider(account))
        .following
        .requests
        .history(
          FollowingRequestsHistoryRequest(
            type: type,
            untilId: untilId,
            limit: 50,
          ),
        );
    _untilId = items.lastOrNull?.id;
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
      final items = await _fetch();
      return PaginationState(
        items: [...?value?.items, ...items],
        isLastLoaded: items.isEmpty,
      );
    });
  }
}
