enum ScoreBand { low, mild, moderate, high }

class AnswerOption {
  const AnswerOption({required this.labelEn, required this.labelAr, required this.value});

  final String labelEn;
  final String labelAr;
  final int value;
}

class AssessmentQuestion {
  const AssessmentQuestion({
    required this.id,
    required this.order,
    required this.textEn,
    required this.textAr,
    required this.options,
    this.isRiskItem = false,
  });

  final String id;
  final int order;
  final String textEn;
  final String textAr;
  final List<AnswerOption> options;

  final bool isRiskItem;

  int get maxValue =>
      options.map((AnswerOption o) => o.value).reduce((int a, int b) => a > b ? a : b);
}

class BandThreshold {
  const BandThreshold({required this.minScore, required this.band});

  final int minScore;
  final ScoreBand band;
}

class Assessment {
  const Assessment({
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.questions,
    required this.thresholds,
    required this.source,
  });

  final String id;
  final String titleEn;
  final String titleAr;
  final String descriptionEn;
  final String descriptionAr;
  final List<AssessmentQuestion> questions;
  final List<BandThreshold> thresholds;

  final String source;

  int get maxScore => questions.fold<int>(
      0, (int sum, AssessmentQuestion q) => sum + q.maxValue);
}

class AssessmentAttempt {
  const AssessmentAttempt({
    required this.id,
    required this.userId,
    required this.assessmentId,
    required this.totalScore,
    required this.maxScore,
    required this.band,
    required this.takenAt,
    required this.riskFlagged,
    this.answers = const <String, int>{},
  });

  final String id;
  final String userId;
  final String assessmentId;
  final int totalScore;
  final int maxScore;
  final ScoreBand band;
  final DateTime takenAt;

  final bool riskFlagged;

  final Map<String, int> answers;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'assessment_id': assessmentId,
        'total_score': totalScore,
        'max_score': maxScore,
        'band': band.name,
        'taken_at': takenAt.toIso8601String(),
        'risk_flagged': riskFlagged ? 1 : 0,
      };

  factory AssessmentAttempt.fromMap(Map<String, Object?> map) =>
      AssessmentAttempt(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        assessmentId: map['assessment_id']! as String,
        totalScore: map['total_score']! as int,
        maxScore: map['max_score']! as int,
        band: ScoreBand.values.firstWhere(
          (ScoreBand b) => b.name == map['band'],
          orElse: () => ScoreBand.low,
        ),
        takenAt: DateTime.parse(map['taken_at']! as String),
        riskFlagged: (map['risk_flagged'] as int? ?? 0) == 1,
      );
}
