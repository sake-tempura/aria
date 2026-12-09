// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'antenna_notes_search_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(AntennaNotesSearchNotifier)
final antennaNotesSearchNotifierProvider = AntennaNotesSearchNotifierFamily._();

final class AntennaNotesSearchNotifierProvider
    extends
        $StreamNotifierProvider<
          AntennaNotesSearchNotifier,
          PaginationState<Note>
        > {
  AntennaNotesSearchNotifierProvider._({
    required AntennaNotesSearchNotifierFamily super.from,
    required (Account, String, String) super.argument,
  }) : super(
         retry: null,
         name: r'antennaNotesSearchNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$antennaNotesSearchNotifierHash();

  @override
  String toString() {
    return r'antennaNotesSearchNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  AntennaNotesSearchNotifier create() => AntennaNotesSearchNotifier();

  @override
  bool operator ==(Object other) {
    return other is AntennaNotesSearchNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$antennaNotesSearchNotifierHash() =>
    r'b9f3b57717603a1573cbb764ea126ddd3b0545f8';

final class AntennaNotesSearchNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          AntennaNotesSearchNotifier,
          AsyncValue<PaginationState<Note>>,
          PaginationState<Note>,
          Stream<PaginationState<Note>>,
          (Account, String, String)
        > {
  AntennaNotesSearchNotifierFamily._()
    : super(
        retry: null,
        name: r'antennaNotesSearchNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AntennaNotesSearchNotifierProvider call(
    Account account,
    String antennaId,
    String query,
  ) => AntennaNotesSearchNotifierProvider._(
    argument: (account, antennaId, query),
    from: this,
  );

  @override
  String toString() => r'antennaNotesSearchNotifierProvider';
}

abstract class _$AntennaNotesSearchNotifier
    extends $StreamNotifier<PaginationState<Note>> {
  late final _$args = ref.$arg as (Account, String, String);
  Account get account => _$args.$1;
  String get antennaId => _$args.$2;
  String get query => _$args.$3;

  Stream<PaginationState<Note>> build(
    Account account,
    String antennaId,
    String query,
  );
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PaginationState<Note>>, PaginationState<Note>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PaginationState<Note>>,
                PaginationState<Note>
              >,
              AsyncValue<PaginationState<Note>>,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, _$args.$2, _$args.$3),
    );
  }
}
