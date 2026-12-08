// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'relays_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(relays)
final relaysProvider = RelaysFamily._();

final class RelaysProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RelaysListResponse>>,
          List<RelaysListResponse>,
          FutureOr<List<RelaysListResponse>>
        >
    with
        $FutureModifier<List<RelaysListResponse>>,
        $FutureProvider<List<RelaysListResponse>> {
  RelaysProvider._({
    required RelaysFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'relaysProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$relaysHash();

  @override
  String toString() {
    return r'relaysProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<RelaysListResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RelaysListResponse>> create(Ref ref) {
    final argument = this.argument as Account;
    return relays(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is RelaysProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$relaysHash() => r'b74d2a1cd640e45d362541765d044e68b79739c1';

final class RelaysFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<List<RelaysListResponse>>, Account> {
  RelaysFamily._()
    : super(
        retry: null,
        name: r'relaysProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  RelaysProvider call(Account account) =>
      RelaysProvider._(argument: account, from: this);

  @override
  String toString() => r'relaysProvider';
}
