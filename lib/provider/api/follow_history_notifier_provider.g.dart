// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'follow_history_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(FollowHistoryNotifier)
final followHistoryNotifierProvider = FollowHistoryNotifierFamily._();

final class FollowHistoryNotifierProvider
    extends
        $StreamNotifierProvider<
          FollowHistoryNotifier,
          PaginationState<FollowingHistoryResponse>
        > {
  FollowHistoryNotifierProvider._({
    required FollowHistoryNotifierFamily super.from,
    required (Account, {FollowHistoryType? type}) super.argument,
  }) : super(
         retry: null,
         name: r'followHistoryNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$followHistoryNotifierHash();

  @override
  String toString() {
    return r'followHistoryNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  FollowHistoryNotifier create() => FollowHistoryNotifier();

  @override
  bool operator ==(Object other) {
    return other is FollowHistoryNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$followHistoryNotifierHash() =>
    r'e02a66e5dc95f1da94878acfaff0a41995389f1f';

final class FollowHistoryNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          FollowHistoryNotifier,
          AsyncValue<PaginationState<FollowingHistoryResponse>>,
          PaginationState<FollowingHistoryResponse>,
          Stream<PaginationState<FollowingHistoryResponse>>,
          (Account, {FollowHistoryType? type})
        > {
  FollowHistoryNotifierFamily._()
    : super(
        retry: null,
        name: r'followHistoryNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FollowHistoryNotifierProvider call(
    Account account, {
    FollowHistoryType? type,
  }) => FollowHistoryNotifierProvider._(
    argument: (account, type: type),
    from: this,
  );

  @override
  String toString() => r'followHistoryNotifierProvider';
}

abstract class _$FollowHistoryNotifier
    extends $StreamNotifier<PaginationState<FollowingHistoryResponse>> {
  late final _$args = ref.$arg as (Account, {FollowHistoryType? type});
  Account get account => _$args.$1;
  FollowHistoryType? get type => _$args.type;

  Stream<PaginationState<FollowingHistoryResponse>> build(
    Account account, {
    FollowHistoryType? type,
  });
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginationState<FollowingHistoryResponse>>,
              PaginationState<FollowingHistoryResponse>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<FollowingHistoryResponse>>,
                PaginationState<FollowingHistoryResponse>
              >,
              AsyncValue<PaginationState<FollowingHistoryResponse>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, type: _$args.type));
  }
}

@ProviderFor(FollowRequestHistoryNotifier)
final followRequestHistoryNotifierProvider =
    FollowRequestHistoryNotifierFamily._();

final class FollowRequestHistoryNotifierProvider
    extends
        $StreamNotifierProvider<
          FollowRequestHistoryNotifier,
          PaginationState<FollowingRequestsHistoryResponse>
        > {
  FollowRequestHistoryNotifierProvider._({
    required FollowRequestHistoryNotifierFamily super.from,
    required (Account, {FollowRequestHistoryType? type}) super.argument,
  }) : super(
         retry: null,
         name: r'followRequestHistoryNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$followRequestHistoryNotifierHash();

  @override
  String toString() {
    return r'followRequestHistoryNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  FollowRequestHistoryNotifier create() => FollowRequestHistoryNotifier();

  @override
  bool operator ==(Object other) {
    return other is FollowRequestHistoryNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$followRequestHistoryNotifierHash() =>
    r'01b137b7fdb88b039f3834b21f5ba74236f4d6a1';

final class FollowRequestHistoryNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          FollowRequestHistoryNotifier,
          AsyncValue<PaginationState<FollowingRequestsHistoryResponse>>,
          PaginationState<FollowingRequestsHistoryResponse>,
          Stream<PaginationState<FollowingRequestsHistoryResponse>>,
          (Account, {FollowRequestHistoryType? type})
        > {
  FollowRequestHistoryNotifierFamily._()
    : super(
        retry: null,
        name: r'followRequestHistoryNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FollowRequestHistoryNotifierProvider call(
    Account account, {
    FollowRequestHistoryType? type,
  }) => FollowRequestHistoryNotifierProvider._(
    argument: (account, type: type),
    from: this,
  );

  @override
  String toString() => r'followRequestHistoryNotifierProvider';
}

abstract class _$FollowRequestHistoryNotifier
    extends $StreamNotifier<PaginationState<FollowingRequestsHistoryResponse>> {
  late final _$args = ref.$arg as (Account, {FollowRequestHistoryType? type});
  Account get account => _$args.$1;
  FollowRequestHistoryType? get type => _$args.type;

  Stream<PaginationState<FollowingRequestsHistoryResponse>> build(
    Account account, {
    FollowRequestHistoryType? type,
  });
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginationState<FollowingRequestsHistoryResponse>>,
              PaginationState<FollowingRequestsHistoryResponse>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<FollowingRequestsHistoryResponse>>,
                PaginationState<FollowingRequestsHistoryResponse>
              >,
              AsyncValue<PaginationState<FollowingRequestsHistoryResponse>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, type: _$args.type));
  }
}
