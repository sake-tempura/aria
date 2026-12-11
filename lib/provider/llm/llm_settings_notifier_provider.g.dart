// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_settings_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TempuraLlmSettingsNotifier)
final tempuraLlmSettingsNotifierProvider = TempuraLlmSettingsNotifierFamily._();

final class TempuraLlmSettingsNotifierProvider
    extends $NotifierProvider<TempuraLlmSettingsNotifier, TempuraLlmSettings> {
  TempuraLlmSettingsNotifierProvider._({
    required TempuraLlmSettingsNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraLlmSettingsNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraLlmSettingsNotifierHash();

  @override
  String toString() {
    return r'tempuraLlmSettingsNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TempuraLlmSettingsNotifier create() => TempuraLlmSettingsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TempuraLlmSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TempuraLlmSettings>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraLlmSettingsNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraLlmSettingsNotifierHash() =>
    r'2de8254487f8d27ff5bdf8dd2d5f891cdac4a5b7';

final class TempuraLlmSettingsNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          TempuraLlmSettingsNotifier,
          TempuraLlmSettings,
          TempuraLlmSettings,
          TempuraLlmSettings,
          Account
        > {
  TempuraLlmSettingsNotifierFamily._()
    : super(
        retry: null,
        name: r'tempuraLlmSettingsNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraLlmSettingsNotifierProvider call(Account account) =>
      TempuraLlmSettingsNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraLlmSettingsNotifierProvider';
}

abstract class _$TempuraLlmSettingsNotifier
    extends $Notifier<TempuraLlmSettings> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  TempuraLlmSettings build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TempuraLlmSettings, TempuraLlmSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TempuraLlmSettings, TempuraLlmSettings>,
              TempuraLlmSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(secureStorage)
final secureStorageProvider = SecureStorageProvider._();

final class SecureStorageProvider
    extends
        $FunctionalProvider<
          FlutterSecureStorage,
          FlutterSecureStorage,
          FlutterSecureStorage
        >
    with $Provider<FlutterSecureStorage> {
  SecureStorageProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secureStorageProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secureStorageHash();

  @$internal
  @override
  $ProviderElement<FlutterSecureStorage> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FlutterSecureStorage create(Ref ref) {
    return secureStorage(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FlutterSecureStorage value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FlutterSecureStorage>(value),
    );
  }
}

String _$secureStorageHash() => r'0cd1b80f91784467390034386f925a0be155bfbd';

@ProviderFor(TempuraLlmApiKeyNotifier)
final tempuraLlmApiKeyNotifierProvider = TempuraLlmApiKeyNotifierFamily._();

final class TempuraLlmApiKeyNotifierProvider
    extends $AsyncNotifierProvider<TempuraLlmApiKeyNotifier, String?> {
  TempuraLlmApiKeyNotifierProvider._({
    required TempuraLlmApiKeyNotifierFamily super.from,
    required (Account, String) super.argument,
  }) : super(
         retry: null,
         name: r'tempuraLlmApiKeyNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraLlmApiKeyNotifierHash();

  @override
  String toString() {
    return r'tempuraLlmApiKeyNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  TempuraLlmApiKeyNotifier create() => TempuraLlmApiKeyNotifier();

  @override
  bool operator ==(Object other) {
    return other is TempuraLlmApiKeyNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraLlmApiKeyNotifierHash() =>
    r'380b08eafc86eba8bf6adc41d3c30c96224f6b67';

final class TempuraLlmApiKeyNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          TempuraLlmApiKeyNotifier,
          AsyncValue<String?>,
          String?,
          FutureOr<String?>,
          (Account, String)
        > {
  TempuraLlmApiKeyNotifierFamily._()
    : super(
        retry: null,
        name: r'tempuraLlmApiKeyNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraLlmApiKeyNotifierProvider call(Account account, String baseUrl) =>
      TempuraLlmApiKeyNotifierProvider._(
        argument: (account, baseUrl),
        from: this,
      );

  @override
  String toString() => r'tempuraLlmApiKeyNotifierProvider';
}

abstract class _$TempuraLlmApiKeyNotifier extends $AsyncNotifier<String?> {
  late final _$args = ref.$arg as (Account, String);
  Account get account => _$args.$1;
  String get baseUrl => _$args.$2;

  FutureOr<String?> build(Account account, String baseUrl);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<String?>, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<String?>, String?>,
              AsyncValue<String?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}
