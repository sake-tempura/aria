import 'package:aria/util/antenna_regex_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts valid regex groups within Tempura limits', () {
    expect(
      validateAntennaRegexGroups([
        ['misskey', '(foo|bar){32}'],
      ]),
      isNull,
    );
  });

  test('rejects Tempura regex limit violations', () {
    expect(
      validateAntennaRegexGroups(List.generate(33, (_) => ['x'])),
      AntennaRegexValidationError.tooManyGroups,
    );
    expect(
      validateAntennaRegexGroups([List.generate(33, (_) => 'x')]),
      AntennaRegexValidationError.tooManyKeywords,
    );
    expect(
      validateAntennaRegexGroups([
        ['x' * 513],
      ]),
      AntennaRegexValidationError.patternTooLong,
    );
    expect(
      validateAntennaRegexGroups([
        ['x{33}'],
      ]),
      AntennaRegexValidationError.repetitionTooLarge,
    );
    expect(
      validateAntennaRegexGroups([
        ['['],
      ]),
      AntennaRegexValidationError.invalidPattern,
    );
  });
}
