// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'external_info_settings_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ExternalInfoSettingsNotifier)
final externalInfoSettingsNotifierProvider =
    ExternalInfoSettingsNotifierProvider._();

final class ExternalInfoSettingsNotifierProvider
    extends
        $NotifierProvider<ExternalInfoSettingsNotifier, ExternalInfoSettings> {
  ExternalInfoSettingsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'externalInfoSettingsNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$externalInfoSettingsNotifierHash();

  @$internal
  @override
  ExternalInfoSettingsNotifier create() => ExternalInfoSettingsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExternalInfoSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExternalInfoSettings>(value),
    );
  }
}

String _$externalInfoSettingsNotifierHash() =>
    r'e513fafd6d2aaea4c397d3a598add73f6faa284a';

abstract class _$ExternalInfoSettingsNotifier
    extends $Notifier<ExternalInfoSettings> {
  ExternalInfoSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ExternalInfoSettings, ExternalInfoSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ExternalInfoSettings, ExternalInfoSettings>,
              ExternalInfoSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
