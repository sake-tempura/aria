// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tl_digest_settings_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TempuraTlDigestSettingsNotifier)
final tempuraTlDigestSettingsNotifierProvider =
    TempuraTlDigestSettingsNotifierFamily._();

final class TempuraTlDigestSettingsNotifierProvider
    extends
        $NotifierProvider<
          TempuraTlDigestSettingsNotifier,
          TempuraTlDigestSettings
        > {
  TempuraTlDigestSettingsNotifierProvider._({
    required TempuraTlDigestSettingsNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraTlDigestSettingsNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraTlDigestSettingsNotifierHash();

  @override
  String toString() {
    return r'tempuraTlDigestSettingsNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TempuraTlDigestSettingsNotifier create() => TempuraTlDigestSettingsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TempuraTlDigestSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TempuraTlDigestSettings>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraTlDigestSettingsNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraTlDigestSettingsNotifierHash() =>
    r'2f8ee210ad3d0d6830994f9f9852c64d92e2c03b';

final class TempuraTlDigestSettingsNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          TempuraTlDigestSettingsNotifier,
          TempuraTlDigestSettings,
          TempuraTlDigestSettings,
          TempuraTlDigestSettings,
          Account
        > {
  TempuraTlDigestSettingsNotifierFamily._()
    : super(
        retry: null,
        name: r'tempuraTlDigestSettingsNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraTlDigestSettingsNotifierProvider call(Account account) =>
      TempuraTlDigestSettingsNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraTlDigestSettingsNotifierProvider';
}

abstract class _$TempuraTlDigestSettingsNotifier
    extends $Notifier<TempuraTlDigestSettings> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  TempuraTlDigestSettings build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<TempuraTlDigestSettings, TempuraTlDigestSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TempuraTlDigestSettings, TempuraTlDigestSettings>,
              TempuraTlDigestSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

@ProviderFor(TempuraTlDigestActivityNotifier)
final tempuraTlDigestActivityNotifierProvider =
    TempuraTlDigestActivityNotifierFamily._();

final class TempuraTlDigestActivityNotifierProvider
    extends
        $NotifierProvider<
          TempuraTlDigestActivityNotifier,
          TempuraTlDigestActivity
        > {
  TempuraTlDigestActivityNotifierProvider._({
    required TempuraTlDigestActivityNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraTlDigestActivityNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraTlDigestActivityNotifierHash();

  @override
  String toString() {
    return r'tempuraTlDigestActivityNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TempuraTlDigestActivityNotifier create() => TempuraTlDigestActivityNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TempuraTlDigestActivity value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TempuraTlDigestActivity>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraTlDigestActivityNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraTlDigestActivityNotifierHash() =>
    r'c013b4b7836b1fb759c3b90a997d6383d6c9c5dc';

final class TempuraTlDigestActivityNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          TempuraTlDigestActivityNotifier,
          TempuraTlDigestActivity,
          TempuraTlDigestActivity,
          TempuraTlDigestActivity,
          Account
        > {
  TempuraTlDigestActivityNotifierFamily._()
    : super(
        retry: null,
        name: r'tempuraTlDigestActivityNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraTlDigestActivityNotifierProvider call(Account account) =>
      TempuraTlDigestActivityNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraTlDigestActivityNotifierProvider';
}

abstract class _$TempuraTlDigestActivityNotifier
    extends $Notifier<TempuraTlDigestActivity> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  TempuraTlDigestActivity build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<TempuraTlDigestActivity, TempuraTlDigestActivity>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TempuraTlDigestActivity, TempuraTlDigestActivity>,
              TempuraTlDigestActivity,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
