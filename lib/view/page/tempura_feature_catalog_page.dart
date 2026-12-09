import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../constant/max_content_width.dart';
import '../../constant/shortcuts.dart';
import '../../i18n/strings.g.dart';
import '../../model/account.dart';
import '../../provider/accounts_notifier_provider.dart';
import '../../provider/misskey_colors_provider.dart';
import '../../provider/tempura_feature_catalog_provider.dart';
import '../../util/launch_url.dart';
import '../../util/tempura_feature_catalog.dart';
import '../widget/error_message.dart';
import '../widget/mfm.dart';

class const TempuraFeatureCatalogPage({super.key}) extends HookConsumerWidget {
  Widget _wrap(Widget child) {
    return Center(
      child: Container(
        width: maxContentWidth,
        margin: const EdgeInsets.symmetric(horizontal: 8.0),
        child: child,
      ),
    );
  }

  Widget _buildMfmLine({
    required Account account,
    required String text,
    double indent = 0.0,
    bool child = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(left: indent, top: 4.0, bottom: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2.0, right: 8.0),
            child: Text(child ? '◦' : '•'),
          ),
          Expanded(
            child: Mfm(account: account, text: text),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required BuildContext context,
    required Account account,
    required TempuraFeatureSection section,
    required Color panelColor,
  }) {
    return Card.filled(
      color: panelColor,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.hardEdge,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(section.title, style: Theme.of(context).textTheme.titleLarge),
            for (final group in section.groups) ...[
              if (group.title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12.0, bottom: 4.0),
                  child: Text(
                    group.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              for (final paragraph in group.paragraphs)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Text(paragraph),
                ),
              for (final item in group.items) ...[
                _buildMfmLine(account: account, text: item.text),
                for (final child in item.children)
                  _buildMfmLine(
                    account: account,
                    text: child,
                    indent: 24.0,
                    child: true,
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(tempuraFeatureCatalogProvider);
    final query = useState('');
    final searchController = useTextEditingController();
    final selectedSectionId = useState<String?>(null);
    final account =
        ref.watch(
          accountsNotifierProvider.select((accounts) => accounts.firstOrNull),
        ) ??
        const Account.dummy();
    final colors = ref.watch(
      misskeyColorsProvider(Theme.of(context).brightness),
    );
    final version = useFuture(useMemoized(PackageInfo.fromPlatform))
        .data
        ?.version;

    return Scaffold(
      appBar: AppBar(title: Text(t.aria.tempuraFeatureCatalog)),
      body: switch (catalogAsync) {
        AsyncError(:final error, :final stackTrace) => ListView(
          children: [
            _wrap(ErrorMessage(error: error, stackTrace: stackTrace)),
            _wrap(
              TextButton.icon(
                onPressed: () => ref.invalidate(tempuraFeatureCatalogProvider),
                icon: const Icon(Icons.refresh),
                label: Text(t.misskey.retry),
              ),
            ),
          ],
        ),
        AsyncValue(value: final catalog?) => () {
          final searching = query.value.trim().isNotEmpty;
          final selectedId =
              catalog.sections.any(
                (section) => section.id == selectedSectionId.value,
              )
              ? selectedSectionId.value
              : null;
          final visibleSections = searching
              ? searchTempuraFeatureCatalog(catalog.sections, query.value)
              : catalog.sections
                    .where(
                      (section) =>
                          selectedId == null || section.id == selectedId,
                    )
                    .toList();
          final resultCount = visibleSections.fold(
            0,
            (count, section) => count + countTempuraFeatureItems(section),
          );
          final totalCount = catalog.sections.fold(
            0,
            (count, section) => count + countTempuraFeatureItems(section),
          );

          return ListView(
            children: [
              const SizedBox(height: 8.0),
              _wrap(
                Card.filled(
                  color: colors.panel,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              color: colors.accent,
                              size: 20.0,
                            ),
                            const SizedBox(width: 8.0),
                            Text(
                              t.aria.featureCatalogGuide,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: colors.accent),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8.0),
                        Text(
                          t.aria.tempuraFeatureCatalog,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        if (catalog.introduction.isNotEmpty) ...[
                          const SizedBox(height: 8.0),
                          Text(catalog.introduction),
                        ],
                        const SizedBox(height: 12.0),
                        Wrap(
                          spacing: 16.0,
                          runSpacing: 4.0,
                          children: [
                            Text(
                              '${t.aria.featureCatalogCategories}: ${catalog.sections.length}',
                            ),
                            Text(t.aria.featureCatalogItems(count: totalCount)),
                            if (version case final version?)
                              Text('${t.misskey.version}: $version'),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: () => launchUrl(
                            ref,
                            Uri.https(
                              'github.com',
                              'lqvp/misskey-tempura/blob/develop/diff.md',
                            ),
                          ),
                          icon: const Icon(Icons.open_in_new, size: 18.0),
                          label: Text(t.aria.featureCatalogSource),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              _wrap(
                Shortcuts(
                  shortcuts: disablingTextShortcuts,
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      labelText: t.aria.featureCatalogSearch,
                      helperText: t.aria.featureCatalogSearchHint,
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: (value) => query.value = value,
                    onTapOutside: (_) => primaryFocus?.unfocus(),
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              SizedBox(
                height: 48.0,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(
                          '${t.aria.featureCatalogAllCategories} ($totalCount)',
                        ),
                        selected: selectedId == null && !searching,
                        onSelected: (_) {
                          selectedSectionId.value = null;
                          searchController.clear();
                          query.value = '';
                        },
                      ),
                    ),
                    for (final section in catalog.sections)
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(
                            '${section.title} (${countTempuraFeatureItems(section)})',
                          ),
                          selected: selectedId == section.id && !searching,
                          onSelected: (_) {
                            selectedSectionId.value = section.id;
                            searchController.clear();
                            query.value = '';
                          },
                        ),
                      ),
                  ],
                ),
              ),
              _wrap(
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          searching
                              ? t.aria.featureCatalogResults(
                                  query: query.value.trim(),
                                )
                              : selectedId == null
                              ? t.aria.featureCatalogAllCategories
                              : catalog.sections
                                        .firstWhereOrNull(
                                          (section) => section.id == selectedId,
                                        )
                                        ?.title ??
                                    t.aria.featureCatalogAllCategories,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      Text(t.aria.featureCatalogItems(count: resultCount)),
                    ],
                  ),
                ),
              ),
              if (visibleSections.isEmpty)
                _wrap(
                  Card.filled(
                    color: colors.panel,
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          const Icon(Icons.search_off),
                          Text(t.misskey.notFound),
                          TextButton(
                            onPressed: () {
                              searchController.clear();
                              query.value = '';
                            },
                            child: Text(t.misskey.reset),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                for (final section in visibleSections) ...[
                  _wrap(
                    _buildSection(
                      context: context,
                      account: account,
                      section: section,
                      panelColor: colors.panel,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                ],
              if (catalog.notes.isNotEmpty)
                _wrap(
                  Card.filled(
                    color: colors.panel,
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.hardEdge,
                    child: ExpansionTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(t.aria.featureCatalogNotes),
                      children: [
                        for (final note in catalog.notes)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              16.0,
                              0.0,
                              16.0,
                              8.0,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(note),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16.0),
            ],
          );
        }(),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
