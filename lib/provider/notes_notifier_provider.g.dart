// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notes_notifier_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(ReactionPendingNotifier)
final reactionPendingNotifierProvider = ReactionPendingNotifierFamily._();

final class ReactionPendingNotifierProvider
    extends $NotifierProvider<ReactionPendingNotifier, bool> {
  ReactionPendingNotifierProvider._({
    required ReactionPendingNotifierFamily super.from,
    required (Account, String, String) super.argument,
  }) : super(
         retry: null,
         name: r'reactionPendingNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reactionPendingNotifierHash();

  @override
  String toString() {
    return r'reactionPendingNotifierProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  ReactionPendingNotifier create() => ReactionPendingNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ReactionPendingNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reactionPendingNotifierHash() =>
    r'74ad1c51abd6338b5ecfb65a4d86735a3ed4be2f';

final class ReactionPendingNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          ReactionPendingNotifier,
          bool,
          bool,
          bool,
          (Account, String, String)
        > {
  ReactionPendingNotifierFamily._()
    : super(
        retry: null,
        name: r'reactionPendingNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  ReactionPendingNotifierProvider call(
    Account account,
    String noteId,
    String reaction,
  ) => ReactionPendingNotifierProvider._(
    argument: (account, noteId, reaction),
    from: this,
  );

  @override
  String toString() => r'reactionPendingNotifierProvider';
}

abstract class _$ReactionPendingNotifier extends $Notifier<bool> {
  late final _$args = ref.$arg as (Account, String, String);
  Account get account => _$args.$1;
  String get noteId => _$args.$2;
  String get reaction => _$args.$3;

  bool build(Account account, String noteId, String reaction);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(_$args.$1, _$args.$2, _$args.$3),
    );
  }
}

@ProviderFor(NotesNotifier)
final notesNotifierProvider = NotesNotifierFamily._();

final class NotesNotifierProvider
    extends $NotifierProvider<NotesNotifier, void> {
  NotesNotifierProvider._({
    required NotesNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'notesNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$notesNotifierHash();

  @override
  String toString() {
    return r'notesNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  NotesNotifier create() => NotesNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is NotesNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$notesNotifierHash() => r'386b8ecf7b56890aa91ebc43364925d11ce3eec4';

final class NotesNotifierFamily extends $Family
    with $ClassFamilyOverride<NotesNotifier, void, void, void, Account> {
  NotesNotifierFamily._()
    : super(
        retry: null,
        name: r'notesNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  NotesNotifierProvider call(Account account) =>
      NotesNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'notesNotifierProvider';
}

abstract class _$NotesNotifier extends $Notifier<void> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  void build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
