// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'antenna_removed_note_ids_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(AntennaRemovedNoteIdsNotifier)
final antennaRemovedNoteIdsNotifierProvider =
    AntennaRemovedNoteIdsNotifierFamily._();

final class AntennaRemovedNoteIdsNotifierProvider
    extends $NotifierProvider<AntennaRemovedNoteIdsNotifier, Set<String>> {
  AntennaRemovedNoteIdsNotifierProvider._({
    required AntennaRemovedNoteIdsNotifierFamily super.from,
    required (Account, String) super.argument,
  }) : super(
         retry: null,
         name: r'antennaRemovedNoteIdsNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$antennaRemovedNoteIdsNotifierHash();

  @override
  String toString() {
    return r'antennaRemovedNoteIdsNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  AntennaRemovedNoteIdsNotifier create() => AntennaRemovedNoteIdsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AntennaRemovedNoteIdsNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$antennaRemovedNoteIdsNotifierHash() =>
    r'6529e1acb906fab18abab524a2ea6c6afc6a14db';

final class AntennaRemovedNoteIdsNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          AntennaRemovedNoteIdsNotifier,
          Set<String>,
          Set<String>,
          Set<String>,
          (Account, String)
        > {
  AntennaRemovedNoteIdsNotifierFamily._()
    : super(
        retry: null,
        name: r'antennaRemovedNoteIdsNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AntennaRemovedNoteIdsNotifierProvider call(
    Account account,
    String antennaId,
  ) => AntennaRemovedNoteIdsNotifierProvider._(
    argument: (account, antennaId),
    from: this,
  );

  @override
  String toString() => r'antennaRemovedNoteIdsNotifierProvider';
}

abstract class _$AntennaRemovedNoteIdsNotifier extends $Notifier<Set<String>> {
  late final _$args = ref.$arg as (Account, String);
  Account get account => _$args.$1;
  String get antennaId => _$args.$2;

  Set<String> build(Account account, String antennaId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}
