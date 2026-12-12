// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'login_risk_footprints_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(loginRiskFootprintsAvailable)
final loginRiskFootprintsAvailableProvider =
    LoginRiskFootprintsAvailableFamily._();

final class LoginRiskFootprintsAvailableProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  LoginRiskFootprintsAvailableProvider._({
    required LoginRiskFootprintsAvailableFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'loginRiskFootprintsAvailableProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loginRiskFootprintsAvailableHash();

  @override
  String toString() {
    return r'loginRiskFootprintsAvailableProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as Account;
    return loginRiskFootprintsAvailable(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LoginRiskFootprintsAvailableProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loginRiskFootprintsAvailableHash() =>
    r'201169a55be041c19972b1a2e22866cd675fa5af';

final class LoginRiskFootprintsAvailableFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, Account> {
  LoginRiskFootprintsAvailableFamily._()
    : super(
        retry: null,
        name: r'loginRiskFootprintsAvailableProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoginRiskFootprintsAvailableProvider call(Account account) =>
      LoginRiskFootprintsAvailableProvider._(argument: account, from: this);

  @override
  String toString() => r'loginRiskFootprintsAvailableProvider';
}

@ProviderFor(LoginRiskFootprintsNotifier)
final loginRiskFootprintsNotifierProvider =
    LoginRiskFootprintsNotifierFamily._();

final class LoginRiskFootprintsNotifierProvider
    extends
        $StreamNotifierProvider<
          LoginRiskFootprintsNotifier,
          PaginationState<Signin>
        > {
  LoginRiskFootprintsNotifierProvider._({
    required LoginRiskFootprintsNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'loginRiskFootprintsNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$loginRiskFootprintsNotifierHash();

  @override
  String toString() {
    return r'loginRiskFootprintsNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  LoginRiskFootprintsNotifier create() => LoginRiskFootprintsNotifier();

  @override
  bool operator ==(Object other) {
    return other is LoginRiskFootprintsNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$loginRiskFootprintsNotifierHash() =>
    r'4316a68f093a7ea36dec9a603e7c1b2dfb367c64';

final class LoginRiskFootprintsNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          LoginRiskFootprintsNotifier,
          AsyncValue<PaginationState<Signin>>,
          PaginationState<Signin>,
          Stream<PaginationState<Signin>>,
          Account
        > {
  LoginRiskFootprintsNotifierFamily._()
    : super(
        retry: null,
        name: r'loginRiskFootprintsNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  LoginRiskFootprintsNotifierProvider call(Account account) =>
      LoginRiskFootprintsNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'loginRiskFootprintsNotifierProvider';
}

abstract class _$LoginRiskFootprintsNotifier
    extends $StreamNotifier<PaginationState<Signin>> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  Stream<PaginationState<Signin>> build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PaginationState<Signin>>,
              PaginationState<Signin>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<Signin>>,
                PaginationState<Signin>
              >,
              AsyncValue<PaginationState<Signin>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
