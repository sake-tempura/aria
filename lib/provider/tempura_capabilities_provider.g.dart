// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tempura_capabilities_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tempuraCapabilities)
final tempuraCapabilitiesProvider = TempuraCapabilitiesFamily._();

final class TempuraCapabilitiesProvider
    extends
        $FunctionalProvider<
          AsyncValue<TempuraCapabilities>,
          TempuraCapabilities,
          FutureOr<TempuraCapabilities>
        >
    with
        $FutureModifier<TempuraCapabilities>,
        $FutureProvider<TempuraCapabilities> {
  TempuraCapabilitiesProvider._({
    required TempuraCapabilitiesFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraCapabilitiesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraCapabilitiesHash();

  @override
  String toString() {
    return r'tempuraCapabilitiesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<TempuraCapabilities> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TempuraCapabilities> create(Ref ref) {
    final argument = this.argument as Account;
    return tempuraCapabilities(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraCapabilitiesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraCapabilitiesHash() =>
    r'b97d38c4d31db2d954de88f5695c00b45b20468a';

final class TempuraCapabilitiesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<TempuraCapabilities>, Account> {
  TempuraCapabilitiesFamily._()
    : super(
        retry: null,
        name: r'tempuraCapabilitiesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  TempuraCapabilitiesProvider call(Account account) =>
      TempuraCapabilitiesProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraCapabilitiesProvider';
}
