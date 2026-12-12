import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import '../user_relations_revision_provider.dart';
import 'misskey_provider.dart';

part 'mutings_notifier_provider.g.dart';

@riverpod
class MutingsNotifier extends _$MutingsNotifier {
  @override
  Stream<PaginationState<Muting>> build(Account account) async* {
    final response = await _fetchMutings();
    yield PaginationState.fromIterable(response);
    if (response.isNotEmpty && response.length < 10) {
      await loadMore();
    }
  }

  Misskey get _misskey => ref.read(misskeyProvider(account));

  Future<Iterable<Muting>> _fetchMutings({String? untilId}) async {
    final mutings = await _misskey.mute.list(MuteListRequest(untilId: untilId));
    if (untilId != null) {
      return mutings.where((muting) => muting.id.compareTo(untilId) < 0);
    } else {
      return mutings;
    }
  }

  Future<void> loadMore({bool skipError = false}) async {
    if (!ref.mounted || state.isLoading || (state.hasError && !skipError)) {
      return;
    }
    final value = skipError ? state.value : await future;
    if (!ref.mounted) {
      return;
    }
    if (value?.isLastLoaded ?? false) {
      return;
    }
    bool shouldLoadMore = false;
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(() async {
      final response = await _fetchMutings(
        untilId: value?.items.lastOrNull?.id,
      );
      shouldLoadMore = response.isNotEmpty && response.length < 5;
      return PaginationState(
        items: [...?value?.items, ...response],
        isLastLoaded: response.isEmpty,
      );
    });
    if (!ref.mounted) {
      return;
    }
    state = next;
    if (shouldLoadMore) {
      await loadMore();
    }
  }

  Future<void> delete(String userId) async {
    await _misskey.mute.delete(MuteDeleteRequest(userId: userId));
    ref.read(userRelationsRevisionNotifierProvider(account).notifier).bump();
    final value = state.value;
    if (value != null) {
      state = AsyncValue.data(
        value.copyWith(
          items: value.items
              .where((muting) => muting.muteeId != userId)
              .toList(),
        ),
      );
    }
  }
}
