// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fx_twitter_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(fxTweet)
final fxTweetProvider = FxTweetFamily._();

final class FxTweetProvider
    extends $FunctionalProvider<AsyncValue<FxTweet>, FxTweet, FutureOr<FxTweet>>
    with $FutureModifier<FxTweet>, $FutureProvider<FxTweet> {
  FxTweetProvider._({
    required FxTweetFamily super.from,
    required (String, String, String) super.argument,
  }) : super(
         retry: null,
         name: r'fxTweetProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$fxTweetHash();

  @override
  String toString() {
    return r'fxTweetProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<FxTweet> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<FxTweet> create(Ref ref) {
    final argument = this.argument as (String, String, String);
    return fxTweet(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is FxTweetProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$fxTweetHash() => r'4c45a697f0fa82b92ceeb6019f19077bb080a077';

final class FxTweetFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<FxTweet>, (String, String, String)> {
  FxTweetFamily._()
    : super(
        retry: null,
        name: r'fxTweetProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  FxTweetProvider call(String provider, String screenName, String tweetId) =>
      FxTweetProvider._(argument: (provider, screenName, tweetId), from: this);

  @override
  String toString() => r'fxTweetProvider';
}
