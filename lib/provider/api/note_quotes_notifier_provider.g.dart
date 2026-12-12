// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'note_quotes_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(NoteQuotesNotifier)
final noteQuotesNotifierProvider = NoteQuotesNotifierFamily._();

final class NoteQuotesNotifierProvider
    extends $StreamNotifierProvider<NoteQuotesNotifier, PaginationState<Note>> {
  NoteQuotesNotifierProvider._({
    required NoteQuotesNotifierFamily super.from,
    required (Account, String) super.argument,
  }) : super(
         retry: null,
         name: r'noteQuotesNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$noteQuotesNotifierHash();

  @override
  String toString() {
    return r'noteQuotesNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  NoteQuotesNotifier create() => NoteQuotesNotifier();

  @override
  bool operator ==(Object other) {
    return other is NoteQuotesNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$noteQuotesNotifierHash() =>
    r'd40e0a2e0227cca90e286d8fc648d8af60003f81';

final class NoteQuotesNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          NoteQuotesNotifier,
          AsyncValue<PaginationState<Note>>,
          PaginationState<Note>,
          Stream<PaginationState<Note>>,
          (Account, String)
        > {
  NoteQuotesNotifierFamily._()
    : super(
        retry: null,
        name: r'noteQuotesNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  NoteQuotesNotifierProvider call(Account account, String noteId) =>
      NoteQuotesNotifierProvider._(argument: (account, noteId), from: this);

  @override
  String toString() => r'noteQuotesNotifierProvider';
}

abstract class _$NoteQuotesNotifier
    extends $StreamNotifier<PaginationState<Note>> {
  late final _$args = ref.$arg as (Account, String);
  Account get account => _$args.$1;
  String get noteId => _$args.$2;

  Stream<PaginationState<Note>> build(Account account, String noteId);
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
    return element.handleCreate(ref, () => build(_$args.$1, _$args.$2));
  }
}
