// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'listenbrainz_profile_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(listenBrainzProfile)
final listenBrainzProfileProvider = ListenBrainzProfileFamily._();

final class ListenBrainzProfileProvider
    extends
        $FunctionalProvider<
          AsyncValue<ListenBrainzProfileTrack?>,
          ListenBrainzProfileTrack?,
          FutureOr<ListenBrainzProfileTrack?>
        >
    with
        $FutureModifier<ListenBrainzProfileTrack?>,
        $FutureProvider<ListenBrainzProfileTrack?> {
  ListenBrainzProfileProvider._({
    required ListenBrainzProfileFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'listenBrainzProfileProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$listenBrainzProfileHash();

  @override
  String toString() {
    return r'listenBrainzProfileProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ListenBrainzProfileTrack?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ListenBrainzProfileTrack?> create(Ref ref) {
    final argument = this.argument as String;
    return listenBrainzProfile(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ListenBrainzProfileProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$listenBrainzProfileHash() =>
    r'800af54cf5965b3f9739d14d88ae32d9a40a5d9f';

final class ListenBrainzProfileFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<ListenBrainzProfileTrack?>, String> {
  ListenBrainzProfileFamily._()
    : super(
        retry: null,
        name: r'listenBrainzProfileProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ListenBrainzProfileProvider call(String username) =>
      ListenBrainzProfileProvider._(argument: username, from: this);

  @override
  String toString() => r'listenBrainzProfileProvider';
}
