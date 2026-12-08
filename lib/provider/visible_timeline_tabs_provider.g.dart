// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'visible_timeline_tabs_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(visibleTimelineTabs)
final visibleTimelineTabsProvider = VisibleTimelineTabsProvider._();

final class VisibleTimelineTabsProvider
    extends
        $FunctionalProvider<
          List<TabSettings>,
          List<TabSettings>,
          List<TabSettings>
        >
    with $Provider<List<TabSettings>> {
  VisibleTimelineTabsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'visibleTimelineTabsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$visibleTimelineTabsHash();

  @$internal
  @override
  $ProviderElement<List<TabSettings>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<TabSettings> create(Ref ref) {
    return visibleTimelineTabs(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<TabSettings> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<TabSettings>>(value),
    );
  }
}

String _$visibleTimelineTabsHash() =>
    r'aef354951e63400388bf4291481d334d6e86dbf3';
