import 'package:english_listening/models/dictation_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DictationSessionTracker', () {
    test('one attempted sentence does not count the others as correct', () {
      final tracker = DictationSessionTracker();
      tracker.record(
        cueId: 'cue-1',
        expected: 'Hello world',
        typed: 'Hello world',
        accuracy: 100,
        isCorrect: true,
      );

      final summary = tracker.summarize(10);
      expect(summary.totalCues, 10);
      expect(summary.attemptedCues, 1);
      expect(summary.firstAttemptCorrect, 1);
      expect(summary.unattemptedCues, 9);
      expect(summary.averageFirstAttemptAccuracy, 100);
    });

    test('retries preserve the first result and never inflate counts', () {
      final tracker = DictationSessionTracker();
      for (final attempt in [
        (typed: 'Hello word', accuracy: 50.0, correct: false),
        (typed: 'Hello world', accuracy: 100.0, correct: true),
        (typed: 'Hello world', accuracy: 100.0, correct: true),
      ]) {
        tracker.record(
          cueId: 'cue-1',
          expected: 'Hello world',
          typed: attempt.typed,
          accuracy: attempt.accuracy,
          isCorrect: attempt.correct,
        );
      }

      final attempts = tracker.attemptsFor('cue-1');
      final summary = tracker.summarize(10);
      expect(attempts.map((attempt) => attempt.attemptNumber), [1, 2, 3]);
      expect(attempts.first.isFirstAttempt, isTrue);
      expect(attempts.first.isCorrect, isFalse);
      expect(attempts.first.scoringVersion, 'word-alignment-v1');
      expect(summary.attemptedCues, 1);
      expect(summary.firstAttemptCorrect, 0);
      expect(summary.retryCount, 2);
      expect(summary.unattemptedCues, 9);
      expect(summary.averageFirstAttemptAccuracy, 50);
    });

    test('empty session has no invented average or correct answers', () {
      final summary = DictationSessionTracker().summarize(4);

      expect(summary.attemptedCues, 0);
      expect(summary.firstAttemptCorrect, 0);
      expect(summary.unattemptedCues, 4);
      expect(summary.retryCount, 0);
      expect(summary.averageFirstAttemptAccuracy, isNull);
    });

    test('reset clears all attempt history', () {
      final tracker = DictationSessionTracker();
      tracker.record(
        cueId: 'cue-1',
        expected: 'Hello',
        typed: 'Hello',
        accuracy: 100,
        isCorrect: true,
      );

      tracker.reset();

      expect(tracker.attemptsFor('cue-1'), isEmpty);
      expect(tracker.summarize(1).attemptedCues, 0);
    });
  });
}
