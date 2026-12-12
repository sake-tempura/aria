import 'package:misskey_dart/misskey_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../model/account.dart';
import '../../model/pagination_state.dart';
import '../token_provider.dart';
import 'endpoints_notifier_provider.dart';
import 'misskey_provider.dart';

part 'login_risk_footprints_notifier_provider.g.dart';

const loginRiskFootprintsNotAvailableErrorId =
    'c614de8d-5423-450b-9cea-e88da2a7e962';
const secureEndpointAccessDeniedErrorId =
    '56f35758-7dd5-468b-8439-5d6fb8ec9b8e';
const nativeUserTokenLength = 16;

@riverpod
FutureOr<bool> loginRiskFootprintsAvailable(Ref ref, Account account) async {
  final endpoints = await ref.watch(
    endpointsNotifierProvider(account.host).future,
  );
  if (!endpoints.contains('i/login-risk-footprints')) {
    return false;
  }
  final token = ref.watch(tokenProvider(account));
  if (token == null || token.length != nativeUserTokenLength) {
    return false;
  }
  try {
    await ref
        .read(misskeyProvider(account))
        .i
        .loginRiskFootprints(const ILoginRiskFootprintsRequest(limit: 1));
    return true;
  } on MisskeyException catch (error) {
    if (error.id == loginRiskFootprintsNotAvailableErrorId ||
        error.id == secureEndpointAccessDeniedErrorId ||
        error.code == 'ACCESS_DENIED') {
      return false;
    }
    rethrow;
  }
}

@riverpod
class LoginRiskFootprintsNotifier extends _$LoginRiskFootprintsNotifier {
  @override
  Stream<PaginationState<Signin>> build(Account account) async* {
    _untilId = null;
    final items = await _fetch();
    yield PaginationState(items: items.toList(), isLastLoaded: items.isEmpty);
  }

  String? _untilId;

  Future<Iterable<Signin>> _fetch() async {
    final untilId = _untilId;
    final items = await ref
        .read(misskeyProvider(account))
        .i
        .loginRiskFootprints(
          ILoginRiskFootprintsRequest(untilId: untilId, limit: 50),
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
