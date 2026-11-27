import 'package:flutter_test/flutter_test.dart';
import 'package:english_listening/utils/scoring.dart';

void main() {
  group('normalizeForCompare', () {
    test('converts to lowercase', () {
      expect(ScoringUtils.normalizeForCompare('Hello World'), 'hello world');
    });

    test('removes punctuation except apostrophe', () {
      expect(
        ScoringUtils.normalizeForCompare('Hello, world! How\'s it going?'),
        'hello world how\'s it going',
      );
    });

    test('collapses multiple spaces', () {
      expect(ScoringUtils.normalizeForCompare('Hello   world'), 'hello world');
    });

    test('trims leading and trailing spaces', () {
      expect(
        ScoringUtils.normalizeForCompare('  hello world  '),
        'hello world',
      );
    });

    test('returns empty string for pure punctuation', () {
      expect(ScoringUtils.normalizeForCompare('...,!!!'), '');
    });
  });

  group('calcAccuracy', () {
    test('perfect match returns 100%', () {
      final accuracy = ScoringUtils.calcAccuracy(
        'Hello, world!',
        'Hello, world!',
      );
      expect(accuracy, 100.0);
    });

    test('word substitution scores one incorrect word', () {
      final accuracy = ScoringUtils.calcAccuracy('Hello, world!', 'Hello word');
      expect(accuracy, 50.0);
    });

    test('case insensitive', () {
      final accuracy = ScoringUtils.calcAccuracy(
        'Hello, World!',
        'hello, world!',
      );
      expect(accuracy, 100.0);
    });

    test('punctuation ignored', () {
      final accuracy = ScoringUtils.calcAccuracy(
        'Hello, world!',
        'hello world',
      );
      expect(accuracy, 100.0);
    });

    test('straight and curly apostrophes are equivalent', () {
      final accuracy = ScoringUtils.calcAccuracy(
        'I don’t know',
        "i don't know",
      );
      expect(accuracy, 100.0);
    });

    test('an omitted word does not misalign later words', () {
      final accuracy = ScoringUtils.calcAccuracy(
        'I will meet you there',
        'I meet you there',
      );
      expect(accuracy, 80.0);
    });

    test('extra words reduce accuracy', () {
      final accuracy = ScoringUtils.calcAccuracy(
        'I am here',
        'I am still here',
      );
      expect(accuracy, closeTo(66.7, 0.1));
    });

    test('empty input returns 0%', () {
      final accuracy = ScoringUtils.calcAccuracy('Hello, world!', '');
      expect(accuracy, 0.0);
    });

    test('both empty returns 100%', () {
      final accuracy = ScoringUtils.calcAccuracy('', '');
      expect(accuracy, 100.0);
    });

    test('pure punctuation input returns 0%', () {
      final accuracy = ScoringUtils.calcAccuracy('Hello, world!', '...,!!!');
      expect(accuracy, 0.0);
    });
  });

  group('buildWordDiff', () {
    test('marks one omission without changing later word alignment', () {
      final diffs = ScoringUtils.buildWordDiff(
        'I will meet you there',
        'I meet you there',
      );

      expect(diffs.length, 5);
      expect(
        diffs.where((diff) => diff.status == WordDiffStatus.omission),
        hasLength(1),
      );
      expect(diffs[1].expected, 'will');
      expect(diffs[1].status, WordDiffStatus.omission);
      expect(
        diffs.where((diff) => diff.status == WordDiffStatus.correct),
        hasLength(4),
      );
    });

    test('marks inserted words', () {
      final diffs = ScoringUtils.buildWordDiff('I am here', 'I am still here');

      final inserted = diffs.singleWhere(
        (diff) => diff.status == WordDiffStatus.insertion,
      );
      expect(inserted.typed, 'still');
    });

    test('distinguishes substitutions from spelling differences', () {
      final substitution = ScoringUtils.buildWordDiff(
        'I have a cat',
        'I have a dog',
      ).singleWhere((diff) => diff.status == WordDiffStatus.substitution);
      final spelling = ScoringUtils.buildWordDiff(
        'Hello world',
        'Hello word',
      ).singleWhere((diff) => diff.status == WordDiffStatus.spelling);

      expect(substitution.expected, 'cat');
      expect(substitution.typed, 'dog');
      expect(spelling.expected, 'world');
      expect(spelling.typed, 'word');
    });
  });

  group('buildCharDiff', () {
    test('correct characters marked correctly', () {
      final diffs = ScoringUtils.buildCharDiff('hello', 'hello');
      expect(diffs.length, 5);
      for (final diff in diffs) {
        expect(diff.status, CharDiffStatus.correct);
      }
    });

    test('incorrect characters marked incorrectly', () {
      final diffs = ScoringUtils.buildCharDiff('hello', 'hallo');
      expect(diffs[1].status, CharDiffStatus.incorrect);
      expect(diffs[1].char, 'e');
      expect(diffs[1].typedChar, 'a');
    });

    test('missing characters marked missing', () {
      final diffs = ScoringUtils.buildCharDiff('hello', 'hel');
      expect(diffs[3].status, CharDiffStatus.missing);
      expect(diffs[4].status, CharDiffStatus.missing);
    });

    test('extra characters marked extra', () {
      final diffs = ScoringUtils.buildCharDiff('hel', 'hello');
      final extraDiffs = diffs.where((d) => d.status == CharDiffStatus.extra);
      expect(extraDiffs.length, 2);
    });
  });
}
