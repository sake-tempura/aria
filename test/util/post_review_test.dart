import 'package:aria/util/post_review.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_util/dummy_drive_file.dart';

void main() {
  test('post review response parses structured result', () {
    final result = parsePostReviewResponse('''
```json
{"summary":"summary","suggestions":["suggestion"],"cw":{"needed":true,"reason":"reason","suggestion":"cw"},"altTexts":[{"fileIndex":2,"alt":"alt"}]}
```
''');

    expect(result, isNotNull);
    expect(result!.summary, 'summary');
    expect(result.suggestions, ['suggestion']);
    expect(result.cw.needed, isTrue);
    expect(result.cw.suggestion, 'cw');
    expect(result.altTexts.single.fileIndex, 2);
    expect(result.altTexts.single.alt, 'alt');
  });

  test('post review response rejects invalid json and invalid alt entries', () {
    expect(parsePostReviewResponse('not json'), isNull);
    final result = parsePostReviewResponse(
      '{"altTexts":[{"fileIndex":0,"alt":"bad"},{"fileIndex":1,"alt":""}]}',
    );
    expect(result, isNotNull);
    expect(result!.altTexts, isEmpty);
  });

  test(
    'post review media selection skips gif and non-images and keeps indexes',
    () {
      final files = [
        dummyDriveFile.copyWith(type: 'video/mp4'),
        dummyDriveFile.copyWith(type: 'image/gif'),
        dummyDriveFile.copyWith(type: 'image/png'),
        dummyDriveFile.copyWith(type: 'image/jpeg'),
      ];

      final selected = selectPostReviewMediaFiles(files);

      expect(selected.map((media) => media.fileIndex), [3, 4]);
    },
  );

  test('post review user content includes draft metadata', () {
    final content = buildPostReviewUserContent(
      text: 'hello\nworld',
      cw: 'cw',
      files: [
        PostReviewMediaFile(
          file: dummyDriveFile.copyWith(
            name: 'image.png',
            type: 'image/png',
            isSensitive: true,
            comment: 'existing',
          ),
          fileIndex: 2,
        ),
      ],
    );

    expect(content, contains('hello world'));
    expect(content, contains('現在のCW: cw'));
    expect(content, contains('fileIndex: 2'));
    expect(content, contains('existingAlt: existing'));
  });
}
