import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import 'misskey_provider.dart';

part 'invite_codes_notifier_provider.g.dart';

@riverpod
FutureOr<int?> inviteLimit(Ref ref, Account account) async {
  final response = await ref.watch(misskeyProvider(account)).inviteLimit();
  return response.remaining;
}

@riverpod
class InviteCodesNotifier extends _$InviteCodesNotifier {
  @override
  Stream<PaginationState<InviteCode>> build(Account account) async* {
    _untilId = null;
    final items = await _fetch();
    yield PaginationState(items: items.toList(), isLastLoaded: items.isEmpty);
  }

  String? _untilId;

  Future<Iterable<InviteCode>> _fetch() async {
    final untilId = _untilId;
    final items = await ref
        .read(misskeyProvider(account))
        .inviteList(InviteListRequest(untilId: untilId, limit: 30));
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
