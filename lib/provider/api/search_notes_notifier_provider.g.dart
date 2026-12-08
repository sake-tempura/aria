// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_notes_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SearchNotesNotifier)
final searchNotesNotifierProvider = SearchNotesNotifierFamily._();

final class SearchNotesNotifierProvider
    extends
        $StreamNotifierProvider<SearchNotesNotifier, PaginationState<Note>> {
  SearchNotesNotifierProvider._({
    required SearchNotesNotifierFamily super.from,
    required (
      Account,
      String, {
      String? userId,
      String? channelId,
      bool? localOnly,
      String? host,
      String? sinceId,
      String? untilId,
      DateTime? rangeStartAt,
      DateTime? rangeEndAt,
      NotesSearchVisibility? visibility,
      NotesSearchWithWithoutFilter? hasFiles,
      NotesSearchWithWithoutFilter? hasCw,
      NotesSearchWithWithoutFilter? hasReply,
      NotesSearchWithWithoutFilter? hasPoll,
      NotesSearchOperator? searchOperator,
      List<String>? excludeWords,
      bool? advancedSyntax,
    })
    super.argument,
  }) : super(
         retry: null,
         name: r'searchNotesNotifierProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchNotesNotifierHash();

  @override
  String toString() {
    return r'searchNotesNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  SearchNotesNotifier create() => SearchNotesNotifier();

  @override
  bool operator ==(Object other) {
    return other is SearchNotesNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchNotesNotifierHash() =>
    r'a1cbeda5f0224bc5bc6d1ae302cb32e02e2a708c';

final class SearchNotesNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          SearchNotesNotifier,
          AsyncValue<PaginationState<Note>>,
          PaginationState<Note>,
          Stream<PaginationState<Note>>,
          (
            Account,
            String, {
            String? userId,
            String? channelId,
            bool? localOnly,
            String? host,
            String? sinceId,
            String? untilId,
            DateTime? rangeStartAt,
            DateTime? rangeEndAt,
            NotesSearchVisibility? visibility,
            NotesSearchWithWithoutFilter? hasFiles,
            NotesSearchWithWithoutFilter? hasCw,
            NotesSearchWithWithoutFilter? hasReply,
            NotesSearchWithWithoutFilter? hasPoll,
            NotesSearchOperator? searchOperator,
            List<String>? excludeWords,
            bool? advancedSyntax,
          })
        > {
  SearchNotesNotifierFamily._()
    : super(
        retry: null,
        name: r'searchNotesNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  SearchNotesNotifierProvider call(
    Account account,
    String query, {
    String? userId,
    String? channelId,
    bool? localOnly,
    String? host,
    String? sinceId,
    String? untilId,
    DateTime? rangeStartAt,
    DateTime? rangeEndAt,
    NotesSearchVisibility? visibility,
    NotesSearchWithWithoutFilter? hasFiles,
    NotesSearchWithWithoutFilter? hasCw,
    NotesSearchWithWithoutFilter? hasReply,
    NotesSearchWithWithoutFilter? hasPoll,
    NotesSearchOperator? searchOperator,
    List<String>? excludeWords,
    bool? advancedSyntax,
  }) => SearchNotesNotifierProvider._(
    argument: (
      account,
      query,
      userId: userId,
      channelId: channelId,
      localOnly: localOnly,
      host: host,
      sinceId: sinceId,
      untilId: untilId,
      rangeStartAt: rangeStartAt,
      rangeEndAt: rangeEndAt,
      visibility: visibility,
      hasFiles: hasFiles,
      hasCw: hasCw,
      hasReply: hasReply,
      hasPoll: hasPoll,
      searchOperator: searchOperator,
      excludeWords: excludeWords,
      advancedSyntax: advancedSyntax,
    ),
    from: this,
  );

  @override
  String toString() => r'searchNotesNotifierProvider';
}

abstract class _$SearchNotesNotifier
    extends $StreamNotifier<PaginationState<Note>> {
  late final _$args =
      ref.$arg
          as (
            Account,
            String, {
            String? userId,
            String? channelId,
            bool? localOnly,
            String? host,
            String? sinceId,
            String? untilId,
            DateTime? rangeStartAt,
            DateTime? rangeEndAt,
            NotesSearchVisibility? visibility,
            NotesSearchWithWithoutFilter? hasFiles,
            NotesSearchWithWithoutFilter? hasCw,
            NotesSearchWithWithoutFilter? hasReply,
            NotesSearchWithWithoutFilter? hasPoll,
            NotesSearchOperator? searchOperator,
            List<String>? excludeWords,
            bool? advancedSyntax,
          });
  Account get account => _$args.$1;
  String get query => _$args.$2;
  String? get userId => _$args.userId;
  String? get channelId => _$args.channelId;
  bool? get localOnly => _$args.localOnly;
  String? get host => _$args.host;
  String? get sinceId => _$args.sinceId;
  String? get untilId => _$args.untilId;
  DateTime? get rangeStartAt => _$args.rangeStartAt;
  DateTime? get rangeEndAt => _$args.rangeEndAt;
  NotesSearchVisibility? get visibility => _$args.visibility;
  NotesSearchWithWithoutFilter? get hasFiles => _$args.hasFiles;
  NotesSearchWithWithoutFilter? get hasCw => _$args.hasCw;
  NotesSearchWithWithoutFilter? get hasReply => _$args.hasReply;
  NotesSearchWithWithoutFilter? get hasPoll => _$args.hasPoll;
  NotesSearchOperator? get searchOperator => _$args.searchOperator;
  List<String>? get excludeWords => _$args.excludeWords;
  bool? get advancedSyntax => _$args.advancedSyntax;

  Stream<PaginationState<Note>> build(
    Account account,
    String query, {
    String? userId,
    String? channelId,
    bool? localOnly,
    String? host,
    String? sinceId,
    String? untilId,
    DateTime? rangeStartAt,
    DateTime? rangeEndAt,
    NotesSearchVisibility? visibility,
    NotesSearchWithWithoutFilter? hasFiles,
    NotesSearchWithWithoutFilter? hasCw,
    NotesSearchWithWithoutFilter? hasReply,
    NotesSearchWithWithoutFilter? hasPoll,
    NotesSearchOperator? searchOperator,
    List<String>? excludeWords,
    bool? advancedSyntax,
  });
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
      () => build(
        _$args.$1,
        _$args.$2,
        userId: _$args.userId,
        channelId: _$args.channelId,
        localOnly: _$args.localOnly,
        host: _$args.host,
        sinceId: _$args.sinceId,
        untilId: _$args.untilId,
        rangeStartAt: _$args.rangeStartAt,
        rangeEndAt: _$args.rangeEndAt,
        visibility: _$args.visibility,
        hasFiles: _$args.hasFiles,
        hasCw: _$args.hasCw,
        hasReply: _$args.hasReply,
        hasPoll: _$args.hasPoll,
        searchOperator: _$args.searchOperator,
        excludeWords: _$args.excludeWords,
        advancedSyntax: _$args.advancedSyntax,
      ),
    );
  }
}
