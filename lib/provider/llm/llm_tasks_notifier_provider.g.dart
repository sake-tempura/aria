// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_tasks_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TempuraLlmTasksNotifier)
final tempuraLlmTasksNotifierProvider = TempuraLlmTasksNotifierFamily._();

final class TempuraLlmTasksNotifierProvider
    extends $NotifierProvider<TempuraLlmTasksNotifier, List<TempuraLlmTask>> {
  TempuraLlmTasksNotifierProvider._({
    required TempuraLlmTasksNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'tempuraLlmTasksNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$tempuraLlmTasksNotifierHash();

  @override
  String toString() {
    return r'tempuraLlmTasksNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  TempuraLlmTasksNotifier create() => TempuraLlmTasksNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<TempuraLlmTask> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<TempuraLlmTask>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TempuraLlmTasksNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tempuraLlmTasksNotifierHash() =>
    r'492dd85816a9089869ead3de6ee0bd88065687d8';

final class TempuraLlmTasksNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          TempuraLlmTasksNotifier,
          List<TempuraLlmTask>,
          List<TempuraLlmTask>,
          List<TempuraLlmTask>,
          Account
        > {
  TempuraLlmTasksNotifierFamily._()
    : super(
        retry: null,
        name: r'tempuraLlmTasksNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  TempuraLlmTasksNotifierProvider call(Account account) =>
      TempuraLlmTasksNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'tempuraLlmTasksNotifierProvider';
}

abstract class _$TempuraLlmTasksNotifier
    extends $Notifier<List<TempuraLlmTask>> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  List<TempuraLlmTask> build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<List<TempuraLlmTask>, List<TempuraLlmTask>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<TempuraLlmTask>, List<TempuraLlmTask>>,
              List<TempuraLlmTask>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
