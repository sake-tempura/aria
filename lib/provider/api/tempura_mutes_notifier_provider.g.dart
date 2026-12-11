// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tempura_mutes_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(QuoteMutesNotifier)
final quoteMutesNotifierProvider = QuoteMutesNotifierFamily._();

final class QuoteMutesNotifierProvider
    extends
        $StreamNotifierProvider<
          QuoteMutesNotifier,
          PaginationState<QuoteMute>
        > {
  QuoteMutesNotifierProvider._({
    required QuoteMutesNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'quoteMutesNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$quoteMutesNotifierHash();

  @override
  String toString() {
    return r'quoteMutesNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  QuoteMutesNotifier create() => QuoteMutesNotifier();

  @override
  bool operator ==(Object other) {
    return other is QuoteMutesNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$quoteMutesNotifierHash() =>
    r'f2022c8a9370d9a95ebef1d6bc1745bb0197af6a';

final class QuoteMutesNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          QuoteMutesNotifier,
          AsyncValue<PaginationState<QuoteMute>>,
          PaginationState<QuoteMute>,
          Stream<PaginationState<QuoteMute>>,
          Account
        > {
  QuoteMutesNotifierFamily._()
    : super(
        retry: null,
        name: r'quoteMutesNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  QuoteMutesNotifierProvider call(Account account) =>
      QuoteMutesNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'quoteMutesNotifierProvider';
}

abstract class _$QuoteMutesNotifier
    extends $StreamNotifier<PaginationState<QuoteMute>> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  Stream<PaginationState<QuoteMute>> build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginationState<QuoteMute>>,
              PaginationState<QuoteMute>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<QuoteMute>>,
                PaginationState<QuoteMute>
              >,
              AsyncValue<PaginationState<QuoteMute>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(AvatarDecorationMutingsNotifier)
final avatarDecorationMutingsNotifierProvider =
    AvatarDecorationMutingsNotifierFamily._();

final class AvatarDecorationMutingsNotifierProvider
    extends
        $StreamNotifierProvider<
          AvatarDecorationMutingsNotifier,
          PaginationState<AvatarDecorationMuting>
        > {
  AvatarDecorationMutingsNotifierProvider._({
    required AvatarDecorationMutingsNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'avatarDecorationMutingsNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$avatarDecorationMutingsNotifierHash();

  @override
  String toString() {
    return r'avatarDecorationMutingsNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  AvatarDecorationMutingsNotifier create() => AvatarDecorationMutingsNotifier();

  @override
  bool operator ==(Object other) {
    return other is AvatarDecorationMutingsNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$avatarDecorationMutingsNotifierHash() =>
    r'fbae319d7f7112d8f0779ee4a95453f19d1ac24b';

final class AvatarDecorationMutingsNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          AvatarDecorationMutingsNotifier,
          AsyncValue<PaginationState<AvatarDecorationMuting>>,
          PaginationState<AvatarDecorationMuting>,
          Stream<PaginationState<AvatarDecorationMuting>>,
          Account
        > {
  AvatarDecorationMutingsNotifierFamily._()
    : super(
        retry: null,
        name: r'avatarDecorationMutingsNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AvatarDecorationMutingsNotifierProvider call(Account account) =>
      AvatarDecorationMutingsNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'avatarDecorationMutingsNotifierProvider';
}

abstract class _$AvatarDecorationMutingsNotifier
    extends $StreamNotifier<PaginationState<AvatarDecorationMuting>> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  Stream<PaginationState<AvatarDecorationMuting>> build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginationState<AvatarDecorationMuting>>,
              PaginationState<AvatarDecorationMuting>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<AvatarDecorationMuting>>,
                PaginationState<AvatarDecorationMuting>
              >,
              AsyncValue<PaginationState<AvatarDecorationMuting>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(avatarDecorationMutedUserIds)
final avatarDecorationMutedUserIdsProvider =
    AvatarDecorationMutedUserIdsFamily._();

final class AvatarDecorationMutedUserIdsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<String>>,
          Set<String>,
          FutureOr<Set<String>>
        >
    with $FutureModifier<Set<String>>, $FutureProvider<Set<String>> {
  AvatarDecorationMutedUserIdsProvider._({
    required AvatarDecorationMutedUserIdsFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'avatarDecorationMutedUserIdsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$avatarDecorationMutedUserIdsHash();

  @override
  String toString() {
    return r'avatarDecorationMutedUserIdsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Set<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Set<String>> create(Ref ref) {
    final argument = this.argument as Account;
    return avatarDecorationMutedUserIds(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AvatarDecorationMutedUserIdsProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$avatarDecorationMutedUserIdsHash() =>
    r'f8028f6dd6714c091ae6ad9194420bb0ea4d7b77';

final class AvatarDecorationMutedUserIdsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Set<String>>, Account> {
  AvatarDecorationMutedUserIdsFamily._()
    : super(
        retry: null,
        name: r'avatarDecorationMutedUserIdsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AvatarDecorationMutedUserIdsProvider call(Account account) =>
      AvatarDecorationMutedUserIdsProvider._(argument: account, from: this);

  @override
  String toString() => r'avatarDecorationMutedUserIdsProvider';
}
