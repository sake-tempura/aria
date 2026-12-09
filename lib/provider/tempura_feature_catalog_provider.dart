import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../util/tempura_feature_catalog.dart';

part 'tempura_feature_catalog_provider.g.dart';

const tempuraFeatureCatalogAsset = 'assets/misskey/diff.md';

@riverpod
Future<TempuraFeatureCatalog> tempuraFeatureCatalog(Ref ref) async {
  final data = await rootBundle.loadString(tempuraFeatureCatalogAsset);
  final catalog = parseTempuraFeatureCatalog(data);
  if (catalog.sections.isEmpty) {
    throw StateError('Feature catalog has no categories');
  }
  return catalog;
}
