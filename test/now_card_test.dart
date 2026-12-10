import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/domain/entities/relaxation.dart';
import 'package:mindcare/domain/entities/student_life.dart';
import 'package:mindcare/domain/services/recommendation_engine.dart';
import 'package:mindcare/features/relaxation/now_card.dart';

void main() {
  RelaxationExercise ex(String id, RelaxationKind kind) => RelaxationExercise(
        id: id,
        titleEn: id,
        titleAr: id,
        bodyEn: '',
        bodyAr: '',
        kind: kind,
        durationSeconds: 120,
      );

  final List<RelaxationExercise> all = <RelaxationExercise>[
    ex('box_breathing', RelaxationKind.breathing),
    ex('five_senses', RelaxationKind.grounding),
    ex('body_scan', RelaxationKind.mindfulness),
  ];

  Recommendation rec(
    RecommendationKind kind, {
    String? payloadId,
    String code = 'R_TEST',
  }) =>
      Recommendation(
        ruleCode: code,
        kind: kind,
        reasonEn: 'because',
        reasonAr: 'لأنّ',
        priority: 10,
        payloadId: payloadId,
      );

  group('exerciseFor', () {
    test('an explicit payload wins over the category', () {
      final RelaxationExercise? out = NowCard.exerciseFor(
        rec(RecommendationKind.breathing, payloadId: 'five_senses'),
        all,
      );
      expect(out!.id, 'five_senses');
    });

    test('an unknown payload falls back to the category', () {
      final RelaxationExercise? out = NowCard.exerciseFor(
        rec(RecommendationKind.breathing, payloadId: 'does_not_exist'),
        all,
      );
      expect(out!.kind, RelaxationKind.breathing);
    });

    test('each actionable kind maps to its own exercise kind', () {
      expect(NowCard.exerciseFor(rec(RecommendationKind.breathing), all)!.kind,
          RelaxationKind.breathing);
      expect(NowCard.exerciseFor(rec(RecommendationKind.grounding), all)!.kind,
          RelaxationKind.grounding);
      expect(
          NowCard.exerciseFor(rec(RecommendationKind.takeABreak), all)!.kind,
          RelaxationKind.mindfulness);
    });

    test('kinds this tab cannot act on return nothing', () {
      for (final RecommendationKind k in <RecommendationKind>[
        RecommendationKind.bookAppointment,
        RecommendationKind.takeAssessment,
        RecommendationKind.readArticle,
        RecommendationKind.logMood,
        RecommendationKind.focusSession,
        RecommendationKind.planDeadline,
      ]) {
        expect(NowCard.exerciseFor(rec(k), all), isNull,
            reason: '$k would put a button here that leaves this tab');
      }
    });

    test('an empty library yields nothing rather than throwing', () {
      expect(
        NowCard.exerciseFor(
            rec(RecommendationKind.breathing), const <RelaxationExercise>[]),
        isNull,
      );
    });
  });

  group('pick', () {
    test('skips recommendations this tab cannot act on', () {
      final List<Recommendation> recs = <Recommendation>[
        rec(RecommendationKind.bookAppointment, code: 'R_FIRST'),
        rec(RecommendationKind.logMood, code: 'R_SECOND'),
        rec(RecommendationKind.breathing, code: 'R_THIRD'),
      ];
      final (Recommendation, RelaxationExercise)? out =
          NowCard.pick(recs, all);
      expect(out!.$1.ruleCode, 'R_THIRD');
      expect(out.$2.kind, RelaxationKind.breathing);
    });

    test('respects the order it is given', () {
      final List<Recommendation> recs = <Recommendation>[
        rec(RecommendationKind.grounding, code: 'R_A'),
        rec(RecommendationKind.breathing, code: 'R_B'),
      ];
      expect(NowCard.pick(recs, all)!.$1.ruleCode, 'R_A');
    });

    test('returns nothing when no recommendation is actionable here', () {
      final List<Recommendation> recs = <Recommendation>[
        rec(RecommendationKind.bookAppointment),
        rec(RecommendationKind.takeAssessment),
      ];
      expect(NowCard.pick(recs, all), isNull);
    });

    test('returns nothing on an empty list', () {
      expect(NowCard.pick(const <Recommendation>[], all), isNull);
    });

    test('every chosen recommendation carries a reason in both languages',
        () {
      final (Recommendation, RelaxationExercise)? out = NowCard.pick(
        <Recommendation>[rec(RecommendationKind.breathing)],
        all,
      );
      expect(out!.$1.reason(true), isNotEmpty);
      expect(out.$1.reason(false), isNotEmpty);
    });
  });

  group('against the real engine', () {
    test('a stressed day with no entry produces something this tab can do',
        () {
      const RecommendationEngine engine = RecommendationEngine();
      final DateTime now = DateTime(2026, 11, 12, 10);

      final List<Recommendation> recs = engine.evaluate(RecommendationInput(
        recentMoods: const <MoodEntry>[],
        lastAttempt: null,
        recentSessions: const <RelaxationSession>[],
        deadlines: const <Deadline>[],
        focusSessions: const <FocusSession>[],
        now: now,
      ));

      expect(recs, isNotEmpty);
      expect(NowCard.pick(recs, all), isNotNull,
          reason: 'no engine output can be acted on from the Recharge tab');
    });
  });
}
