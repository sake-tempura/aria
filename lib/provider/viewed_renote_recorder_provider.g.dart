// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'viewed_renote_recorder_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(viewedRenoteRecorder)
final viewedRenoteRecorderProvider = ViewedRenoteRecorderProvider._();

final class ViewedRenoteRecorderProvider
    extends
        $FunctionalProvider<
          Future<void> Function(String noteId),
          Future<void> Function(String noteId),
          Future<void> Function(String noteId)
        >
    with $Provider<Future<void> Function(String noteId)> {
  ViewedRenoteRecorderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'viewedRenoteRecorderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$viewedRenoteRecorderHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function(String noteId)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function(String noteId) create(Ref ref) {
    return viewedRenoteRecorder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function(String noteId) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<Future<void> Function(String noteId)>(value),
    );
  }
}

String _$viewedRenoteRecorderHash() =>
    r'3cdb3aa23c1830e48bfdd6feac7e25a5c4623b18';
