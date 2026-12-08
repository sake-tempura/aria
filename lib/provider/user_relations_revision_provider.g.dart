// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_relations_revision_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(UserRelationsRevisionNotifier)
final userRelationsRevisionNotifierProvider =
    UserRelationsRevisionNotifierFamily._();

final class UserRelationsRevisionNotifierProvider
    extends $NotifierProvider<UserRelationsRevisionNotifier, int> {
  UserRelationsRevisionNotifierProvider._({
    required UserRelationsRevisionNotifierFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'userRelationsRevisionNotifierProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$userRelationsRevisionNotifierHash();

  @override
  String toString() {
    return r'userRelationsRevisionNotifierProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  UserRelationsRevisionNotifier create() => UserRelationsRevisionNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is UserRelationsRevisionNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$userRelationsRevisionNotifierHash() =>
    r'eb1c60f4fd2e1ccd1957c6554e8fac31d9938a96';

final class UserRelationsRevisionNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          UserRelationsRevisionNotifier,
          int,
          int,
          int,
          Account
        > {
  UserRelationsRevisionNotifierFamily._()
    : super(
        retry: null,
        name: r'userRelationsRevisionNotifierProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  UserRelationsRevisionNotifierProvider call(Account account) =>
      UserRelationsRevisionNotifierProvider._(argument: account, from: this);

  @override
  String toString() => r'userRelationsRevisionNotifierProvider';
}

abstract class _$UserRelationsRevisionNotifier extends $Notifier<int> {
  late final _$args = ref.$arg as Account;
  Account get account => _$args;

  int build(Account account);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
