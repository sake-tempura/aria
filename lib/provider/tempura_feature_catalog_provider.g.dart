// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tempura_feature_catalog_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tempuraFeatureCatalog)
final tempuraFeatureCatalogProvider = TempuraFeatureCatalogProvider._();

final class TempuraFeatureCatalogProvider
    extends
        $FunctionalProvider<
          AsyncValue<TempuraFeatureCatalog>,
          TempuraFeatureCatalog,
          FutureOr<TempuraFeatureCatalog>
        >
    with
        $FutureModifier<TempuraFeatureCatalog>,
        $FutureProvider<TempuraFeatureCatalog> {
  TempuraFeatureCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tempuraFeatureCatalogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tempuraFeatureCatalogHash();

  @$internal
  @override
  $FutureProviderElement<TempuraFeatureCatalog> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<TempuraFeatureCatalog> create(Ref ref) {
    return tempuraFeatureCatalog(ref);
  }
}

String _$tempuraFeatureCatalogHash() =>
    r'84b4f8f6ec171c2a8519819f271cad727124b77f';
