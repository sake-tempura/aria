// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_service_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tempuraLlmService)
final tempuraLlmServiceProvider = TempuraLlmServiceFamily._();

final class TempuraLlmServiceProvider
    extends
        $FunctionalProvider<
          TempuraLlmService,
          TempuraLlmService,
          TempuraLlmService
        >
    with $Provider<TempuraLlmService> {
  TempuraLlmServiceProvider._({
    required TempuraLlmServiceFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraLlmServiceProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraLlmServiceHash();

  @override
  String toString() {
    return r'tempuraLlmServiceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<TempuraLlmService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TempuraLlmService create(Ref ref) {
    final argument = this.argument as Account;
    return tempuraLlmService(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TempuraLlmService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TempuraLlmService>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraLlmServiceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraLlmServiceHash() => r'419cbfcb0e7827d5e472732643df3935f5c8bfe1';

final class TempuraLlmServiceFamily extends $Family
    with $FunctionalFamilyOverride<TempuraLlmService, Account> {
  TempuraLlmServiceFamily._()
    : super(
        retry: null,
        name: r'tempuraLlmServiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  TempuraLlmServiceProvider call(Account account) =>
      TempuraLlmServiceProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraLlmServiceProvider';
}
