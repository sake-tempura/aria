// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_codes_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(inviteLimit)
final inviteLimitProvider = InviteLimitFamily._();

final class InviteLimitProvider
    extends $FunctionalProvider<AsyncValue<int?>, int?, FutureOr<int?>>
    with $FutureModifier<int?>, $FutureProvider<int?> {
  InviteLimitProvider._({
    required InviteLimitFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'inviteLimitProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$inviteLimitHash();

  @override
  String toString() {
    return r'inviteLimitProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<int?> create(Ref ref) {
    final argument = this.argument as Account;
    return inviteLimit(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is InviteLimitProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$inviteLimitHash() => r'eb06215edc6446b83c3c80afd7578a39105588c7';

final class InviteLimitFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<int?>, Account> {
  InviteLimitFamily._()
    : super(
        retry: null,
        name: r'inviteLimitProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  InviteLimitProvider call(Account account) =>
      InviteLimitProvider._(argument: account, from: this);

  @override
  String toString() => r'inviteLimitProvider';
}

@ProviderFor(InviteCodesNotifier)
final inviteCodesNotifierProvider = InviteCodesNotifierFamily._();

final class InviteCodesNotifierProvider
    extends
        $StreamNotifierProvider<
          InviteCodesNotifier,
          PaginationState<InviteCode>
        > {
  InviteCodesNotifierProvider._({
    required InviteCodesNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'inviteCodesNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$inviteCodesNotifierHash();

  @override
  String toString() {
    return r'inviteCodesNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  InviteCodesNotifier create() => InviteCodesNotifier();

  @override
  bool operator ==(Object other) {
    return other is InviteCodesNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$inviteCodesNotifierHash() =>
    r'2b3d6c357400b221c85f48d9b33f5b2835d015d5';

final class InviteCodesNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          InviteCodesNotifier,
          AsyncValue<PaginationState<InviteCode>>,
          PaginationState<InviteCode>,
          Stream<PaginationState<InviteCode>>,
          Account
        > {
  InviteCodesNotifierFamily._()
    : super(
        retry: null,
        name: r'inviteCodesNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  InviteCodesNotifierProvider call(Account account) =>
      InviteCodesNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'inviteCodesNotifierProvider';
}

abstract class _$InviteCodesNotifier
    extends $StreamNotifier<PaginationState<InviteCode>> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  Stream<PaginationState<InviteCode>> build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginationState<InviteCode>>,
              PaginationState<InviteCode>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<InviteCode>>,
                PaginationState<InviteCode>
              >,
              AsyncValue<PaginationState<InviteCode>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
