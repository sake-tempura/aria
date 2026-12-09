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
         isAutoDispose: false,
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

String _$tempuraLlmServiceHash() => r'4d8818823d796b63c5e6c3c23d8ea27bf30151a4';

final class TempuraLlmServiceFamily extends $Family
    with $FunctionalFamilyOverride<TempuraLlmService, Account> {
  TempuraLlmServiceFamily._()
    : super(
        retry: null,
        name: r'tempuraLlmServiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraLlmServiceProvider call(Account account) =>
      TempuraLlmServiceProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraLlmServiceProvider';
}
