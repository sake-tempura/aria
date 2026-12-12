int measureAntennaRegexLimitExcess(List<List<String>> groups) {
  const groupLimit = 32;
  const keywordsPerGroupLimit = 32;
  const patternMaxLength = 512;
  var excess = groups.length > groupLimit ? groups.length - groupLimit : 0;
  for (final group in groups) {
    if (group.length > keywordsPerGroupLimit) {
      excess += group.length - keywordsPerGroupLimit;
    }
    for (final pattern in group) {
      if (pattern.length > patternMaxLength) {
        excess += pattern.length - patternMaxLength;
      }
    }
  }
  return excess;
}

enum AntennaRegexValidationError {
  tooManyGroups,
  tooManyKeywords,
  patternTooLong,
  repetitionTooLarge,
  invalidPattern,
}

AntennaRegexValidationError? validateAntennaRegexGroups(
  List<List<String>> groups,
) {
  const groupLimit = 32;
  const keywordsPerGroupLimit = 32;
  const patternMaxLength = 512;
  if (groups.length > groupLimit) {
    return AntennaRegexValidationError.tooManyGroups;
  }
  for (final group in groups) {
    if (group.length > keywordsPerGroupLimit) {
      return AntennaRegexValidationError.tooManyKeywords;
    }
    for (final pattern in group) {
      if (pattern.length > patternMaxLength) {
        return AntennaRegexValidationError.patternTooLong;
      }
      for (final match in RegExp(r'\{(\d+)(?:,\d*)?\}').allMatches(pattern)) {
        final count = int.tryParse(match.group(1) ?? '');
        if (count != null && count > 32) {
          return AntennaRegexValidationError.repetitionTooLarge;
        }
      }
      try {
        RegExp(pattern);
      } catch (_) {
        return AntennaRegexValidationError.invalidPattern;
      }
    }
  }
  return null;
}
