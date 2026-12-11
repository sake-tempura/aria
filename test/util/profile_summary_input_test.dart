import 'package:aria/util/profile_summary_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildProfileSummaryInput', () {
    test('should include profile fields and normalized notes', () {
      final result = buildProfileSummaryInput(
        name: 'name',
        location: 'tokyo',
        description: 'hello\nworld',
        notesTexts: const ['first\nnote', 'second   note'],
        maxChars: 96000,
      );

      expect(result.userContent, contains('名前: name'));
      expect(result.userContent, contains('場所: tokyo'));
      expect(result.userContent, contains('自己紹介: hello world'));
      expect(result.userContent, contains('- first note'));
      expect(result.userContent, contains('- second note'));
      expect(result.includedNoteCount, 2);
      expect(result.omittedNoteCount, 0);
    });

    test('should omit notes over the total character budget and say so', () {
      final result = buildProfileSummaryInput(
        name: 'name',
        location: null,
        description: null,
        notesTexts: List.generate(10, (index) => 'note $index ${'x' * 500}'),
        maxChars: 500,
      );

      expect(result.includedNoteCount, lessThan(10));
      expect(result.omittedNoteCount, greaterThan(0));
      expect(result.userContent, contains('文字数上限のため省略'));
    });

    test('should truncate long notes and say so', () {
      final result = buildProfileSummaryInput(
        name: 'name',
        location: null,
        description: null,
        notesTexts: ['x' * 1300],
        maxChars: 96000,
      );

      expect(result.truncatedNoteCount, 1);
      expect(result.userContent, contains('…'));
      expect(result.userContent, contains('長いため途中まで'));
    });
  });
}
