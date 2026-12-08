// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_recommended_preferences_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(serverRecommendedPreferences)
final serverRecommendedPreferencesProvider =
    ServerRecommendedPreferencesFamily._();

final class ServerRecommendedPreferencesProvider
    extends
        $FunctionalProvider<
          ServerRecommendedPreferencesState?,
          ServerRecommendedPreferencesState?,
          ServerRecommendedPreferencesState?
        >
    with $Provider<ServerRecommendedPreferencesState?> {
  ServerRecommendedPreferencesProvider._({
    required ServerRecommendedPreferencesFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'serverRecommendedPreferencesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$serverRecommendedPreferencesHash();

  @override
  String toString() {
    return r'serverRecommendedPreferencesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<ServerRecommendedPreferencesState?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ServerRecommendedPreferencesState? create(Ref ref) {
    final argument = this.argument as Account;
    return serverRecommendedPreferences(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ServerRecommendedPreferencesState? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ServerRecommendedPreferencesState?>(
        value,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ServerRecommendedPreferencesProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$serverRecommendedPreferencesHash() =>
    r'b0f0e8b83765a9bcd768cfbd13181e9194ba2e98';

final class ServerRecommendedPreferencesFamily extends $Family
    with
        $FunctionalFamilyOverride<ServerRecommendedPreferencesState?, Account> {
  ServerRecommendedPreferencesFamily._()
    : super(
        retry: null,
        name: r'serverRecommendedPreferencesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ServerRecommendedPreferencesProvider call(Account account) =>
      ServerRecommendedPreferencesProvider._(argument: account, from: this);

  @override
  String toString() => r'serverRecommendedPreferencesProvider';
}
