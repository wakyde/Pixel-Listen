class ScoringUtils {
  ScoringUtils._();

  static String normalizeForCompare(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp('[\u2018\u2019]'), "'")
        .replaceAll(RegExp(r"[^a-z0-9 ']"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static double calcAccuracy(String expected, String typed) {
    final expectedWords = _tokenize(expected);
    if (expectedWords.isEmpty) {
      return _tokenize(typed).isEmpty ? 100.0 : 0.0;
    }

    final diffs = buildWordDiff(expected, typed);
    final correct = diffs
        .where((diff) => diff.status == WordDiffStatus.correct)
        .length;
    final insertions = diffs
        .where((diff) => diff.status == WordDiffStatus.insertion)
        .length;

    return ((correct - insertions) / expectedWords.length * 100)
        .clamp(0.0, 100.0)
        .toDouble();
  }

  static List<WordDiff> buildWordDiff(String expected, String typed) {
    final expectedWords = _tokenize(expected);
    final typedWords = _tokenize(typed);
    final rows = expectedWords.length + 1;
    final columns = typedWords.length + 1;
    final distances = List.generate(rows, (_) => List<int>.filled(columns, 0));

    for (int i = 0; i < rows; i++) {
      distances[i][0] = i;
    }
    for (int j = 0; j < columns; j++) {
      distances[0][j] = j;
    }

    for (int i = 1; i < rows; i++) {
      for (int j = 1; j < columns; j++) {
        if (expectedWords[i - 1] == typedWords[j - 1]) {
          distances[i][j] = distances[i - 1][j - 1];
        } else {
          distances[i][j] = [
            distances[i - 1][j - 1] + 1,
            distances[i - 1][j] + 1,
            distances[i][j - 1] + 1,
          ].reduce((a, b) => a < b ? a : b);
        }
      }
    }

    final diffs = <WordDiff>[];
    var i = expectedWords.length;
    var j = typedWords.length;
    while (i > 0 || j > 0) {
      if (i > 0 &&
          j > 0 &&
          expectedWords[i - 1] == typedWords[j - 1] &&
          distances[i][j] == distances[i - 1][j - 1]) {
        diffs.add(
          WordDiff(
            expected: expectedWords[i - 1],
            typed: typedWords[j - 1],
            status: WordDiffStatus.correct,
          ),
        );
        i--;
        j--;
      } else if (i > 0 &&
          j > 0 &&
          distances[i][j] == distances[i - 1][j - 1] + 1) {
        final expectedWord = expectedWords[i - 1];
        final typedWord = typedWords[j - 1];
        diffs.add(
          WordDiff(
            expected: expectedWord,
            typed: typedWord,
            status: _isSpellingDifference(expectedWord, typedWord)
                ? WordDiffStatus.spelling
                : WordDiffStatus.substitution,
          ),
        );
        i--;
        j--;
      } else if (i > 0 && distances[i][j] == distances[i - 1][j] + 1) {
        diffs.add(
          WordDiff(
            expected: expectedWords[i - 1],
            status: WordDiffStatus.omission,
          ),
        );
        i--;
      } else {
        diffs.add(
          WordDiff(typed: typedWords[j - 1], status: WordDiffStatus.insertion),
        );
        j--;
      }
    }

    return diffs.reversed.toList();
  }

  static List<String> _tokenize(String text) {
    final normalized = normalizeForCompare(text);
    return normalized.isEmpty ? const [] : normalized.split(' ');
  }

  static bool _isSpellingDifference(String expected, String typed) {
    if (expected.isEmpty || typed.isEmpty || expected[0] != typed[0]) {
      return false;
    }
    final maxLength = expected.length > typed.length
        ? expected.length
        : typed.length;
    final allowedEdits = maxLength >= 6 ? 2 : 1;
    return _levenshteinDistance(expected, typed) <= allowedEdits;
  }

  static int _levenshteinDistance(String a, String b) {
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final distances = List.generate(
      a.length + 1,
      (i) => List<int>.filled(b.length + 1, 0),
    );
    for (int i = 0; i <= a.length; i++) {
      distances[i][0] = i;
    }
    for (int j = 0; j <= b.length; j++) {
      distances[0][j] = j;
    }
    for (int i = 1; i <= a.length; i++) {
      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        distances[i][j] = [
          distances[i - 1][j] + 1,
          distances[i][j - 1] + 1,
          distances[i - 1][j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
    }
    return distances[a.length][b.length];
  }

  static List<CharDiff> buildCharDiff(String expected, String typed) {
    final normalizedExpected = normalizeForCompare(expected);
    final normalizedTyped = normalizeForCompare(typed);
    final diffs = <CharDiff>[];

    final maxLen = normalizedExpected.length > normalizedTyped.length
        ? normalizedExpected.length
        : normalizedTyped.length;

    for (int i = 0; i < maxLen; i++) {
      final expectedChar = i < normalizedExpected.length
          ? normalizedExpected[i]
          : null;
      final typedChar = i < normalizedTyped.length ? normalizedTyped[i] : null;

      if (expectedChar == null) {
        diffs.add(CharDiff(char: typedChar!, status: CharDiffStatus.extra));
      } else if (typedChar == null) {
        diffs.add(CharDiff(char: expectedChar, status: CharDiffStatus.missing));
      } else if (expectedChar == typedChar) {
        diffs.add(CharDiff(char: expectedChar, status: CharDiffStatus.correct));
      } else {
        diffs.add(
          CharDiff(
            char: expectedChar,
            typedChar: typedChar,
            status: CharDiffStatus.incorrect,
          ),
        );
      }
    }

    return diffs;
  }
}

enum WordDiffStatus { correct, spelling, substitution, omission, insertion }

class WordDiff {
  final String? expected;
  final String? typed;
  final WordDiffStatus status;

  const WordDiff({this.expected, this.typed, required this.status});
}

enum CharDiffStatus { correct, incorrect, missing, extra }

class CharDiff {
  final String char;
  final String? typedChar;
  final CharDiffStatus status;

  const CharDiff({required this.char, this.typedChar, required this.status});
}
