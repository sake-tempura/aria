// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tl_digest_service_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tempuraTlDigestService)
final tempuraTlDigestServiceProvider = TempuraTlDigestServiceFamily._();

final class TempuraTlDigestServiceProvider
    extends
        $FunctionalProvider<
          TempuraTlDigestService,
          TempuraTlDigestService,
          TempuraTlDigestService
        >
    with $Provider<TempuraTlDigestService> {
  TempuraTlDigestServiceProvider._({
    required TempuraTlDigestServiceFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraTlDigestServiceProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraTlDigestServiceHash();

  @override
  String toString() {
    return r'tempuraTlDigestServiceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<TempuraTlDigestService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TempuraTlDigestService create(Ref ref) {
    final argument = this.argument as Account;
    return tempuraTlDigestService(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TempuraTlDigestService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TempuraTlDigestService>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraTlDigestServiceProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraTlDigestServiceHash() =>
    r'717df648b709e5fe86a748216f511a33112ba4a1';

final class TempuraTlDigestServiceFamily extends $Family
    with $FunctionalFamilyOverride<TempuraTlDigestService, Account> {
  TempuraTlDigestServiceFamily._()
    : super(
        retry: null,
        name: r'tempuraTlDigestServiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraTlDigestServiceProvider call(Account account) =>
      TempuraTlDigestServiceProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraTlDigestServiceProvider';
}
