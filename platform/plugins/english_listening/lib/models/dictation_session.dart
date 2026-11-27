class DictationAttempt {
  final String cueId;
  final String expected;
  final String typed;
  final double accuracy;
  final bool isCorrect;
  final int attemptNumber;
  final DateTime recordedAt;
  final String scoringVersion;

  const DictationAttempt({
    required this.cueId,
    required this.expected,
    required this.typed,
    required this.accuracy,
    required this.isCorrect,
    required this.attemptNumber,
    required this.recordedAt,
    this.scoringVersion = DictationSessionTracker.scoringVersion,
  });

  bool get isFirstAttempt => attemptNumber == 1;
}

class DictationSessionSummary {
  final int totalCues;
  final int attemptedCues;
  final int unattemptedCues;
  final int firstAttemptCorrect;
  final int retryCount;
  final double? averageFirstAttemptAccuracy;

  const DictationSessionSummary({
    required this.totalCues,
    required this.attemptedCues,
    required this.unattemptedCues,
    required this.firstAttemptCorrect,
    required this.retryCount,
    required this.averageFirstAttemptAccuracy,
  });
}

class DictationSessionTracker {
  static const scoringVersion = 'word-alignment-v1';

  final Map<String, List<DictationAttempt>> _attemptsByCue = {};

  void record({
    required String cueId,
    required String expected,
    required String typed,
    required double accuracy,
    required bool isCorrect,
    DateTime? recordedAt,
  }) {
    final attempts = _attemptsByCue.putIfAbsent(cueId, () => []);
    attempts.add(
      DictationAttempt(
        cueId: cueId,
        expected: expected,
        typed: typed,
        accuracy: accuracy,
        isCorrect: isCorrect,
        attemptNumber: attempts.length + 1,
        recordedAt: recordedAt ?? DateTime.now(),
      ),
    );
  }

  List<DictationAttempt> attemptsFor(String cueId) {
    return List.unmodifiable(_attemptsByCue[cueId] ?? const []);
  }

  DictationSessionSummary summarize(int totalCues) {
    final firstAttempts = _attemptsByCue.values
        .where((attempts) => attempts.isNotEmpty)
        .map((attempts) => attempts.first)
        .toList();
    final attemptedCues = firstAttempts.length;
    final attemptCount = _attemptsByCue.values.fold<int>(
      0,
      (sum, attempts) => sum + attempts.length,
    );

    return DictationSessionSummary(
      totalCues: totalCues,
      attemptedCues: attemptedCues,
      unattemptedCues: (totalCues - attemptedCues).clamp(0, totalCues),
      firstAttemptCorrect: firstAttempts
          .where((attempt) => attempt.isCorrect)
          .length,
      retryCount: attemptCount - attemptedCues,
      averageFirstAttemptAccuracy: firstAttempts.isEmpty
          ? null
          : firstAttempts.fold<double>(
                  0,
                  (sum, attempt) => sum + attempt.accuracy,
                ) /
                firstAttempts.length,
    );
  }

  void reset() {
    _attemptsByCue.clear();
  }
}
