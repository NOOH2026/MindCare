import '../entities/assessment.dart';

class ScoringException implements Exception {
  ScoringException(this.message);
  final String message;
  @override
  String toString() => 'ScoringException: $message';
}

class ScoringResult {
  const ScoringResult({
    required this.totalScore,
    required this.maxScore,
    required this.band,
    required this.riskFlagged,
  });

  final int totalScore;
  final int maxScore;
  final ScoreBand band;

  final bool riskFlagged;

  double get percentage => maxScore == 0 ? 0 : totalScore / maxScore;
}

class ScoringService {
  const ScoringService();

  ScoringResult score(Assessment assessment, Map<String, int> answers) {
    if (assessment.questions.isEmpty) {
      throw ScoringException('Assessment "${assessment.id}" has no questions');
    }

    int total = 0;
    bool risk = false;

    for (final AssessmentQuestion q in assessment.questions) {
      if (!answers.containsKey(q.id)) {
        throw ScoringException('Question "${q.id}" was not answered');
      }

      final int value = answers[q.id]!;
      final bool isValid =
          q.options.any((AnswerOption o) => o.value == value);
      if (!isValid) {
        throw ScoringException(
          'Value $value is not an option of question "${q.id}"',
        );
      }

      total += value;
      if (q.isRiskItem && value > 0) risk = true;
    }

    return ScoringResult(
      totalScore: total,
      maxScore: assessment.maxScore,
      band: bandFor(assessment, total),
      riskFlagged: risk,
    );
  }

  ScoreBand bandFor(Assessment assessment, int total) {
    if (assessment.thresholds.isEmpty) {
      throw ScoringException(
        'Assessment "${assessment.id}" has no band thresholds',
      );
    }

    final List<BandThreshold> sorted =
        List<BandThreshold>.of(assessment.thresholds)
          ..sort((BandThreshold a, BandThreshold b) =>
              b.minScore.compareTo(a.minScore));

    for (final BandThreshold t in sorted) {
      if (total >= t.minScore) return t.band;
    }

    return sorted.last.band;
  }
}
