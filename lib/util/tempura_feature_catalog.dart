import 'package:unorm_dart/unorm_dart.dart' as unorm;

class const TempuraFeatureItem({
  required final String text,
  required final List<String> children,
});

class const TempuraFeatureGroup({
  required final String title,
  required final List<String> paragraphs,
  required final List<TempuraFeatureItem> items,
});

class const TempuraFeatureSection({
  required final String id,
  required final String title,
  required final List<TempuraFeatureGroup> groups,
});

class const TempuraFeatureCatalog({
  required final String introduction,
  required final List<String> notes,
  required final List<TempuraFeatureSection> sections,
});

String stripTempuraFeatureCatalogComments(String markdown) {
  final result = StringBuffer();
  var index = 0;
  var codeFenceLength = 0;

  int backtickRunLengthAt(int start) {
    var end = start;
    while (end < markdown.length && markdown[end] == '`') {
      end++;
    }
    return end - start;
  }

  bool hasClosingBacktickRun(int start, int runLength) {
    var cursor = start;
    while (cursor < markdown.length &&
        markdown[cursor] != '\n' &&
        markdown[cursor] != '\r') {
      if (markdown[cursor] == r'\') {
        cursor += 2;
        continue;
      }
      if (markdown[cursor] == '`') {
        final length = backtickRunLengthAt(cursor);
        if (length == runLength) return true;
        cursor += length;
        continue;
      }
      cursor++;
    }
    return false;
  }

  while (index < markdown.length) {
    if (codeFenceLength == 0 && markdown.startsWith('<!--', index)) {
      final end = markdown.indexOf('-->', index + 4);
      if (end < 0) break;
      index = end + 3;
      continue;
    }

    if (markdown[index] == r'\') {
      final end = index + 2 <= markdown.length ? index + 2 : markdown.length;
      result.write(markdown.substring(index, end));
      index = end;
      continue;
    }

    if (markdown[index] == '\n' || markdown[index] == '\r') {
      codeFenceLength = 0;
      result.write(markdown[index]);
      index++;
      continue;
    }

    if (markdown[index] == '`') {
      final runLength = backtickRunLengthAt(index);
      final end = index + runLength;
      if (codeFenceLength == 0) {
        if (hasClosingBacktickRun(end, runLength)) {
          codeFenceLength = runLength;
        }
      } else if (runLength == codeFenceLength) {
        codeFenceLength = 0;
      }
      result.write(markdown.substring(index, end));
      index = end;
      continue;
    }

    result.write(markdown[index]);
    index++;
  }

  return result.toString();
}

TempuraFeatureCatalog parseTempuraFeatureCatalog(String markdown) {
  final sections = <TempuraFeatureSection>[];
  final introduction = <String>[];
  final notes = <String>[];
  final sectionGroups = <List<TempuraFeatureGroup>>[];
  var currentGroups = <TempuraFeatureGroup>[];
  var groupTitle = '';
  var groupParagraphs = <String>[];
  var hasGroup = false;
  String? itemText;
  List<String>? itemChildren;
  final itemsBuffer = <({String text, List<String> children})>[];
  var inNotes = false;
  var paragraphContinues = false;

  void closeItem() {
    if (itemText case final text?) {
      itemsBuffer.add((text: text, children: itemChildren ?? []));
    }
    itemText = null;
    itemChildren = null;
  }

  void closeGroup() {
    if (!hasGroup) return;
    closeItem();
    final items = itemsBuffer
        .map(
          (item) => TempuraFeatureItem(
            text: item.text,
            children: List.unmodifiable(item.children),
          ),
        )
        .toList();
    currentGroups.add(
      TempuraFeatureGroup(
        title: groupTitle,
        paragraphs: List.unmodifiable(groupParagraphs),
        items: List.unmodifiable(items),
      ),
    );
    itemsBuffer.clear();
    groupParagraphs = [];
    hasGroup = false;
  }

  void closeSection() {
    closeGroup();
    sectionGroups.add(List.unmodifiable(currentGroups));
    currentGroups = [];
  }

  void startGroup(String title) {
    closeGroup();
    hasGroup = true;
    groupTitle = title;
    groupParagraphs = [];
  }

  final visible = stripTempuraFeatureCatalogComments(markdown);
  var sectionIndex = -1;
  for (final raw in visible.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('# ')) {
      paragraphContinues = false;
      continue;
    }
    if (line.startsWith('## ')) {
      if (sectionIndex >= 0) {
        closeSection();
      }
      sectionIndex++;
      sections.add(
        TempuraFeatureSection(
          id: 'section-${sections.length + 1}',
          title: line.substring(3),
          groups: const [],
        ),
      );
      inNotes = false;
      paragraphContinues = false;
      continue;
    }
    if (sectionIndex < 0) {
      if (line == '注意事項') {
        inNotes = true;
      } else if (line.startsWith('* ')) {
        notes.add(line.substring(2));
      } else if (!inNotes) {
        introduction.add(line);
      }
      continue;
    }
    if (!hasGroup || line.startsWith('### ')) {
      startGroup(line.startsWith('### ') ? line.substring(4) : '');
      paragraphContinues = false;
      if (line.startsWith('### ')) continue;
    }
    if (line.startsWith('* ')) {
      final text = line.substring(2);
      if (RegExp(r'^\s+\*').hasMatch(raw) && itemText != null) {
        itemChildren ??= [];
        itemChildren!.add(text);
      } else {
        closeItem();
        itemText = text;
        itemChildren = [];
      }
      paragraphContinues = false;
    } else if (RegExp(r'^\s+').hasMatch(raw) && itemText != null) {
      if (itemChildren?.isNotEmpty ?? false) {
        itemChildren![itemChildren!.length - 1] = '${itemChildren!.last} $line';
      } else {
        itemText = '$itemText $line';
      }
    } else {
      closeItem();
      if (paragraphContinues && groupParagraphs.isNotEmpty) {
        groupParagraphs[groupParagraphs.length - 1] =
            '${groupParagraphs.last} $line';
      } else {
        groupParagraphs.add(line);
      }
      paragraphContinues = true;
    }
  }
  if (sectionIndex >= 0) {
    closeSection();
  }

  final completeSections = <TempuraFeatureSection>[];
  for (var index = 0; index < sections.length; index++) {
    final section = sections[index];
    completeSections.add(
      TempuraFeatureSection(
        id: section.id,
        title: section.title,
        groups: index < sectionGroups.length ? sectionGroups[index] : const [],
      ),
    );
  }

  return TempuraFeatureCatalog(
    introduction: introduction.join(' '),
    notes: List.unmodifiable(notes),
    sections: List.unmodifiable(completeSections),
  );
}

String _normalizeTempuraFeatureCatalogText(String text) {
  return unorm.nfkc(text).toLowerCase();
}

List<TempuraFeatureSection> searchTempuraFeatureCatalog(
  List<TempuraFeatureSection> sections,
  String query,
) {
  final terms = _normalizeTempuraFeatureCatalogText(query)
      .trim()
      .split(RegExp(r'\s+'))
      .where((term) => term.isNotEmpty)
      .toList();
  if (terms.isEmpty) return sections;

  bool matches(List<String> texts) {
    final text = _normalizeTempuraFeatureCatalogText(texts.join(' '));
    return terms.every(text.contains);
  }

  return sections.expand((section) {
    final groups = section.groups.expand((group) {
      if (matches([section.title, group.title])) return [group];
      final paragraphs = group.paragraphs
          .where(
            (paragraph) => matches([section.title, group.title, paragraph]),
          )
          .toList();
      final items = group.items
          .where(
            (item) => matches([
              section.title,
              group.title,
              item.text,
              ...item.children,
            ]),
          )
          .toList();
      if (items.isEmpty && paragraphs.isEmpty) {
        return const <TempuraFeatureGroup>[];
      }
      return [
        TempuraFeatureGroup(
          title: group.title,
          paragraphs: items.isNotEmpty ? group.paragraphs : paragraphs,
          items: items,
        ),
      ];
    }).toList();
    if (groups.isEmpty) return const <TempuraFeatureSection>[];
    return [
      TempuraFeatureSection(
        id: section.id,
        title: section.title,
        groups: groups,
      ),
    ];
  }).toList();
}

int countTempuraFeatureItems(TempuraFeatureSection section) {
  return section.groups.fold(0, (count, group) => count + group.items.length);
}
