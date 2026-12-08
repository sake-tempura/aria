// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timeline_tabs_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TimelineTabsNotifier)
final timelineTabsNotifierProvider = TimelineTabsNotifierProvider._();

final class TimelineTabsNotifierProvider
    extends $NotifierProvider<TimelineTabsNotifier, List<TabSettings>> {
  TimelineTabsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'timelineTabsNotifierProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$timelineTabsNotifierHash();

  @$internal
  @override
  TimelineTabsNotifier create() => TimelineTabsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<TabSettings> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<TabSettings>>(value),
    );
  }
}

String _$timelineTabsNotifierHash() =>
    r'd6fb1011cc0664780779b3d5e7f72e961cc411cb';

abstract class _$TimelineTabsNotifier extends $Notifier<List<TabSettings>> {
  List<TabSettings> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<TabSettings>, List<TabSettings>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<TabSettings>, List<TabSettings>>,
              List<TabSettings>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
