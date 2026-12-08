// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reaction_visibility_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(reactionVisibility)
final reactionVisibilityProvider = ReactionVisibilityFamily._();

final class ReactionVisibilityProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  ReactionVisibilityProvider._({
    required ReactionVisibilityFamily super.from,
    required (Account, String, String, int) super.argument,
  }) : super(
         retry: null,
         name: r'reactionVisibilityProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reactionVisibilityHash();

  @override
  String toString() {
    return r'reactionVisibilityProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as (Account, String, String, int);
    return reactionVisibility(
      ref,
      argument.$1,
      argument.$2,
      argument.$3,
      argument.$4,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ReactionVisibilityProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reactionVisibilityHash() =>
    r'507ef7b490cda6c3612efa75733c611378346f37';

final class ReactionVisibilityFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<bool>,
          (Account, String, String, int)
        > {
  ReactionVisibilityFamily._()
    : super(
        retry: null,
        name: r'reactionVisibilityProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ReactionVisibilityProvider call(
    Account account,
    String noteId,
    String emoji,
    int count,
  ) => ReactionVisibilityProvider._(
    argument: (account, noteId, emoji, count),
    from: this,
  );

  @override
  String toString() => r'reactionVisibilityProvider';
}
