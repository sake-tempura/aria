import 'package:aria/provider/tempura_feature_catalog_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads and parses the bundled feature catalog', () async {
    final container = ProviderContainer.test();
    addTearDown(container.dispose);

    final catalog = await container.read(tempuraFeatureCatalogProvider.future);

    expect(catalog.introduction, contains('Misskey-Tempura'));
    expect(catalog.notes, isNotEmpty);
    expect(catalog.sections, hasLength(9));
    expect(
      catalog.sections.map((section) => section.title),
      contains('プライバシー・公開範囲'),
    );
  });
}
