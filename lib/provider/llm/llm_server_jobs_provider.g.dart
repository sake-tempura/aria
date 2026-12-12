// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_server_jobs_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tempuraLlmServerJobs)
final tempuraLlmServerJobsProvider = TempuraLlmServerJobsFamily._();

final class TempuraLlmServerJobsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<NotesLlmJob>>,
          List<NotesLlmJob>,
          FutureOr<List<NotesLlmJob>>
        >
    with
        $FutureModifier<List<NotesLlmJob>>,
        $FutureProvider<List<NotesLlmJob>> {
  TempuraLlmServerJobsProvider._({
    required TempuraLlmServerJobsFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraLlmServerJobsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraLlmServerJobsHash();

  @override
  String toString() {
    return r'tempuraLlmServerJobsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<NotesLlmJob>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<NotesLlmJob>> create(Ref ref) {
    final argument = this.argument as Account;
    return tempuraLlmServerJobs(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraLlmServerJobsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraLlmServerJobsHash() =>
    r'89584de102a92794b073add880cc385066d259b6';

final class TempuraLlmServerJobsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<NotesLlmJob>>, Account> {
  TempuraLlmServerJobsFamily._()
    : super(
        retry: null,
        name: r'tempuraLlmServerJobsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  TempuraLlmServerJobsProvider call(Account account) =>
      TempuraLlmServerJobsProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraLlmServerJobsProvider';
}
