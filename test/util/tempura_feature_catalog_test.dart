import 'package:aria/util/tempura_feature_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses introduction, notes, sections, groups, items, and children', () {
    final catalog = parseTempuraFeatureCatalog('''
<!--
maintainer comment
-->
# Misskey-Tempura の独自機能

Introduction first line.
Introduction continued line.

注意事項

* note one
* note two

## Privacy

### Visibility

Group paragraph first.
continued paragraph.

* **Feature**: description
  * child detail
    continued child detail
  * second child
* second feature
  continued second feature

## Notes

plain section paragraph
''');

    expect(
      catalog.introduction,
      'Introduction first line. Introduction continued line.',
    );
    expect(catalog.notes, ['note one', 'note two']);
    expect(catalog.sections, hasLength(2));

    final privacy = catalog.sections[0];
    expect(privacy.id, 'section-1');
    expect(privacy.title, 'Privacy');
    expect(privacy.groups, hasLength(1));
    expect(privacy.groups[0].title, 'Visibility');
    expect(privacy.groups[0].paragraphs, [
      'Group paragraph first. continued paragraph.',
    ]);
    expect(privacy.groups[0].items, hasLength(2));
    expect(privacy.groups[0].items[0].text, '**Feature**: description');
    expect(privacy.groups[0].items[0].children, [
      'child detail continued child detail',
      'second child',
    ]);
    expect(
      privacy.groups[0].items[1].text,
      'second feature continued second feature',
    );

    final notes = catalog.sections[1];
    expect(notes.groups[0].title, isEmpty);
    expect(notes.groups[0].paragraphs, ['plain section paragraph']);
  });

  test('strips maintainer comments outside inline code only', () {
    final stripped = stripTempuraFeatureCatalogComments(
      'before <!-- hidden --> middle `<!-- visible -->` after',
    );

    expect(stripped, 'before  middle `<!-- visible -->` after');
    expect(
      stripTempuraFeatureCatalogComments('unclosed `code <!-- hidden -->'),
      'unclosed `code ',
    );
    expect(
      stripTempuraFeatureCatalogComments(
        'start `code\n<!-- hidden -->\nend`',
      ),
      'start `code\n\nend`',
    );
    expect(
      stripTempuraFeatureCatalogComments(
        r'escaped \`code\` <!-- hidden -->',
      ),
      r'escaped \`code\` ',
    );
  });

  test('searches across section titles, item text, and children', () {
    final catalog = parseTempuraFeatureCatalog('''
# title

## Privacy

### Visibility

* semi public note
  * local timeline is hidden

## Notes

### Search

* advanced filters
''');

    final results = searchTempuraFeatureCatalog(catalog.sections, 'ＬＯＣＡＬ');
    expect(results, hasLength(1));
    expect(results[0].title, 'Privacy');
    expect(results[0].groups[0].items, hasLength(1));
    expect(countTempuraFeatureItems(results[0]), 1);

    final sectionResults = searchTempuraFeatureCatalog(
      catalog.sections,
      'notes',
    );
    expect(sectionResults, hasLength(1));
    expect(sectionResults[0].title, 'Notes');
  });
}
