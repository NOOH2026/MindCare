import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/data/seed/assessments_seed.dart';
import 'package:mindcare/domain/entities/assessment.dart';
import 'package:mindcare/domain/services/scoring_service.dart';

void main() {
  const ScoringService scoring = ScoringService();

  const List<AnswerOption> opts = <AnswerOption>[
    AnswerOption(labelEn: 'A', labelAr: 'أ', value: 0),
    AnswerOption(labelEn: 'B', labelAr: 'ب', value: 1),
    AnswerOption(labelEn: 'C', labelAr: 'ج', value: 2),
    AnswerOption(labelEn: 'D', labelAr: 'د', value: 3),
  ];

  Assessment build({
    int questions = 4,
    List<BandThreshold>? thresholds,
    bool lastIsRisk = false,
  }) {
    return Assessment(
      id: 'test',
      titleEn: 'T',
      titleAr: 'ت',
      descriptionEn: '',
      descriptionAr: '',
      source: 'test',
      thresholds: thresholds ??
          const <BandThreshold>[
            BandThreshold(minScore: 0, band: ScoreBand.low),
            BandThreshold(minScore: 4, band: ScoreBand.mild),
            BandThreshold(minScore: 7, band: ScoreBand.moderate),
            BandThreshold(minScore: 10, band: ScoreBand.high),
          ],
      questions: List<AssessmentQuestion>.generate(
        questions,
        (int i) => AssessmentQuestion(
          id: 'q$i',
          order: i,
          textEn: '',
          textAr: '',
          options: opts,
          isRiskItem: lastIsRisk && i == questions - 1,
        ),
      ),
    );
  }

  group('totals', () {
    test('sums the chosen values', () {
      final Assessment a = build();
      final ScoringResult r = scoring.score(
        a,
        <String, int>{'q0': 1, 'q1': 2, 'q2': 0, 'q3': 3},
      );
      expect(r.totalScore, 6);
    });

    test('all-zero answers score zero, not the band floor', () {
      final ScoringResult r = scoring.score(
        build(),
        <String, int>{'q0': 0, 'q1': 0, 'q2': 0, 'q3': 0},
      );
      expect(r.totalScore, 0);
      expect(r.band, ScoreBand.low);
    });

    test('maxScore is the sum of per-question maxima', () {
      expect(build().maxScore, 12);
    });

    test('percentage is score over max', () {
      final ScoringResult r = scoring.score(
        build(),
        <String, int>{'q0': 3, 'q1': 3, 'q2': 0, 'q3': 0},
      );
      expect(r.percentage, 0.5);
    });
  });

  group('band boundaries', () {
    final Assessment a = build(questions: 5);

    void expectBand(int total, ScoreBand band) {
      expect(scoring.bandFor(a, total), band, reason: 'total=$total');
    }

    test('below the first threshold is low', () {
      expectBand(0, ScoreBand.low);
      expectBand(3, ScoreBand.low);
    });

    test('exactly at a threshold takes the higher band', () {
      expectBand(4, ScoreBand.mild);
      expectBand(7, ScoreBand.moderate);
      expectBand(10, ScoreBand.high);
    });

    test('one below a threshold stays in the lower band', () {
      expectBand(3, ScoreBand.low);
      expectBand(6, ScoreBand.mild);
      expectBand(9, ScoreBand.moderate);
    });

    test('above the top threshold stays high', () {
      expectBand(15, ScoreBand.high);
    });

    test('thresholds declared out of order still resolve correctly', () {
      final Assessment shuffled = build(
        thresholds: const <BandThreshold>[
          BandThreshold(minScore: 10, band: ScoreBand.high),
          BandThreshold(minScore: 0, band: ScoreBand.low),
          BandThreshold(minScore: 7, band: ScoreBand.moderate),
          BandThreshold(minScore: 4, band: ScoreBand.mild),
        ],
      );
      expect(scoring.bandFor(shuffled, 0), ScoreBand.low);
      expect(scoring.bandFor(shuffled, 5), ScoreBand.mild);
      expect(scoring.bandFor(shuffled, 8), ScoreBand.moderate);
      expect(scoring.bandFor(shuffled, 12), ScoreBand.high);
    });
  });

  group('risk item', () {
    test('any non-zero answer flags risk even when the total is lowest', () {
      final Assessment a = build(questions: 4, lastIsRisk: true);
      final ScoringResult r = scoring.score(
        a,
        <String, int>{'q0': 0, 'q1': 0, 'q2': 0, 'q3': 1},
      );
      expect(r.totalScore, 1);
      expect(r.band, ScoreBand.low);
      expect(r.riskFlagged, isTrue);
    });

    test('a zero answer on the risk item does not flag, however high the total',
        () {
      final Assessment a = build(questions: 4, lastIsRisk: true);
      final ScoringResult r = scoring.score(
        a,
        <String, int>{'q0': 3, 'q1': 3, 'q2': 3, 'q3': 0},
      );
      expect(r.totalScore, 9);
      expect(r.band, ScoreBand.moderate);
      expect(r.riskFlagged, isFalse);
    });
  });

  group('validation', () {
    test('a missing answer throws instead of scoring a partial total', () {
      expect(
        () => scoring.score(build(), <String, int>{'q0': 1, 'q1': 1}),
        throwsA(isA<ScoringException>()),
      );
    });

    test('a value outside the options throws', () {
      expect(
        () => scoring.score(
          build(),
          <String, int>{'q0': 9, 'q1': 0, 'q2': 0, 'q3': 0},
        ),
        throwsA(isA<ScoringException>()),
      );
    });

    test('a negative value throws', () {
      expect(
        () => scoring.score(
          build(),
          <String, int>{'q0': -1, 'q1': 0, 'q2': 0, 'q3': 0},
        ),
        throwsA(isA<ScoringException>()),
      );
    });
  });

  group('shipped questionnaires', () {
    for (final Assessment a in AssessmentsSeed.all()) {
      test('${a.id}: a full-zero run scores 0 and lands in the lowest band',
          () {
        final Map<String, int> answers = <String, int>{
          for (final AssessmentQuestion q in a.questions) q.id: 0,
        };
        final ScoringResult r = scoring.score(a, answers);
        expect(r.totalScore, 0);
        expect(r.band, ScoreBand.low);
        expect(r.riskFlagged, isFalse);
      });

      test('${a.id}: a full-max run reaches maxScore and the highest band',
          () {
        final Map<String, int> answers = <String, int>{
          for (final AssessmentQuestion q in a.questions) q.id: q.maxValue,
        };
        final ScoringResult r = scoring.score(a, answers);
        expect(r.totalScore, a.maxScore);
        expect(r.band, ScoreBand.high);
      });

      test('${a.id}: every band is reachable', () {
        final Set<ScoreBand> seen = <ScoreBand>{};
        for (int total = 0; total <= a.maxScore; total++) {
          seen.add(scoring.bandFor(a, total));
        }
        expect(seen, containsAll(<ScoreBand>{ScoreBand.low, ScoreBand.high}));
        for (final BandThreshold t in a.thresholds) {
          expect(t.minScore, lessThanOrEqualTo(a.maxScore),
              reason: 'band ${t.band.name} is unreachable in ${a.id}');
        }
      });

      test('${a.id}: question ids are unique', () {
        final Set<String> ids =
            a.questions.map((AssessmentQuestion q) => q.id).toSet();
        expect(ids.length, a.questions.length);
      });
    }

    test('the wellbeing questionnaire has exactly one risk item', () {
      final int risky = AssessmentsSeed.generalWellbeing.questions
          .where((AssessmentQuestion q) => q.isRiskItem)
          .length;
      expect(risky, 1);
    });
  });
}
