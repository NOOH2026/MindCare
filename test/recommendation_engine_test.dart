import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/core/config/features.dart';
import 'package:mindcare/domain/entities/assessment.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/domain/entities/relaxation.dart';
import 'package:mindcare/domain/services/recommendation_engine.dart';

void main() {
  const RecommendationEngine engine = RecommendationEngine();
  final DateTime now = DateTime(2026, 11, 10, 14);

  MoodEntry mood(MoodType type, int daysAgo) {
    final DateTime day = MoodEntry.dayOf(now.subtract(Duration(days: daysAgo)));
    return MoodEntry(
      id: 'm$daysAgo',
      userId: 'u1',
      mood: type,
      entryDate: day,
      createdAt: day,
    );
  }

  RecommendationInput input({
    List<MoodEntry> moods = const <MoodEntry>[],
    AssessmentAttempt? attempt,
    List<RelaxationSession> sessions = const <RelaxationSession>[],
  }) =>
      RecommendationInput(
        recentMoods: moods,
        lastAttempt: attempt,
        recentSessions: sessions,
        now: now,
      );

  AssessmentAttempt attemptWith(ScoreBand band, {int daysAgo = 0}) =>
      AssessmentAttempt(
        id: 'a1',
        userId: 'u1',
        assessmentId: 'x',
        totalScore: 10,
        maxScore: 24,
        band: band,
        takenAt: now.subtract(Duration(days: daysAgo)),
        riskFlagged: false,
      );

  Set<String> codesOf(List<Recommendation> list) =>
      list.map((Recommendation r) => r.ruleCode).toSet();

  group('R1 — nothing logged today', () {
    test('fires when there is no entry for today', () {
      expect(codesOf(engine.evaluate(input())), contains('R1_NO_ENTRY_TODAY'));
    });

    test('does not fire once today is logged', () {
      final List<Recommendation> out =
          engine.evaluate(input(moods: <MoodEntry>[mood(MoodType.calm, 0)]));
      expect(codesOf(out), isNot(contains('R1_NO_ENTRY_TODAY')));
    });

    test('yesterday\'s entry does not satisfy today', () {
      final List<Recommendation> out =
          engine.evaluate(input(moods: <MoodEntry>[mood(MoodType.calm, 1)]));
      expect(codesOf(out), contains('R1_NO_ENTRY_TODAY'));
    });
  });

  group('R2 — assessment band', () {
    test('moderate fires', () {
      expect(codesOf(engine.evaluate(input(attempt: attemptWith(ScoreBand.moderate)))),
          contains('R2_ASSESSMENT_MODERATE'));
    });

    test('high fires', () {
      expect(codesOf(engine.evaluate(input(attempt: attemptWith(ScoreBand.high)))),
          contains('R2_ASSESSMENT_HIGH'));
    });

    test('low does not fire', () {
      final Set<String> codes =
          codesOf(engine.evaluate(input(attempt: attemptWith(ScoreBand.low))));
      expect(codes.any((String c) => c.startsWith('R2_')), isFalse);
    });
  });

  group('R3 — a run of low days', () {
    test('three consecutive low days fire it', () {
      final List<MoodEntry> moods = <MoodEntry>[
        mood(MoodType.sad, 0),
        mood(MoodType.anxious, 1),
        mood(MoodType.stressed, 2),
      ];
      expect(codesOf(engine.evaluate(input(moods: moods))),
          contains('R3_LOW_RUN_3_DAYS'));
    });

    test('two low days are not enough', () {
      final List<MoodEntry> moods = <MoodEntry>[
        mood(MoodType.sad, 0),
        mood(MoodType.sad, 1),
      ];
      expect(codesOf(engine.evaluate(input(moods: moods))),
          isNot(contains('R3_LOW_RUN_3_DAYS')));
    });

    test('a good day breaks the run', () {
      final List<MoodEntry> moods = <MoodEntry>[
        mood(MoodType.sad, 0),
        mood(MoodType.happy, 1),
        mood(MoodType.sad, 2),
        mood(MoodType.sad, 3),
      ];
      expect(codesOf(engine.evaluate(input(moods: moods))),
          isNot(contains('R3_LOW_RUN_3_DAYS')));
    });

    test('a missing day breaks the run rather than extending it', () {
      final List<MoodEntry> moods = <MoodEntry>[
        mood(MoodType.sad, 0),
        mood(MoodType.sad, 1),
        mood(MoodType.sad, 3),
        mood(MoodType.sad, 4),
      ];
      expect(codesOf(engine.evaluate(input(moods: moods))),
          isNot(contains('R3_LOW_RUN_3_DAYS')));
    });

    test('tired counts as neutral, not low', () {
      final List<MoodEntry> moods = <MoodEntry>[
        mood(MoodType.sad, 0),
        mood(MoodType.tired, 1),
        mood(MoodType.sad, 2),
      ];
      expect(codesOf(engine.evaluate(input(moods: moods))),
          isNot(contains('R3_LOW_RUN_3_DAYS')));
    });
  });

  group('R4 / R5 — today\'s mood', () {
    test('stressed today suggests breathing', () {
      final List<Recommendation> out = engine
          .evaluate(input(moods: <MoodEntry>[mood(MoodType.stressed, 0)]));
      expect(codesOf(out), contains('R4_TODAY_TENSE'));
    });

    test('sad today suggests reading', () {
      final List<Recommendation> out =
          engine.evaluate(input(moods: <MoodEntry>[mood(MoodType.sad, 0)]));
      expect(codesOf(out), contains('R5_TODAY_LOW'));
    });

    test('a calm day triggers neither', () {
      final Set<String> codes = codesOf(
          engine.evaluate(input(moods: <MoodEntry>[mood(MoodType.calm, 0)])));
      expect(codes, isNot(contains('R4_TODAY_TENSE')));
      expect(codes, isNot(contains('R5_TODAY_LOW')));
    });
  });

  group('R6 — practice', () {
    RelaxationSession session({required int daysAgo, bool completed = true}) =>
        RelaxationSession(
          id: 's1',
          userId: 'u1',
          exerciseId: 'box_breathing',
          startedAt: now.subtract(Duration(days: daysAgo)),
          secondsCompleted: 120,
          completed: completed,
        );

    test('fires when nothing was practised this week', () {
      expect(codesOf(engine.evaluate(input())), contains('R6_NO_PRACTICE_7D'));
    });

    test('a completed session this week silences it', () {
      final List<Recommendation> out = engine.evaluate(
          input(sessions: <RelaxationSession>[session(daysAgo: 2)]));
      expect(codesOf(out), isNot(contains('R6_NO_PRACTICE_7D')));
    });

    test('an abandoned session does not count as practice', () {
      final List<Recommendation> out = engine.evaluate(input(
          sessions: <RelaxationSession>[
            session(daysAgo: 2, completed: false)
          ]));
      expect(codesOf(out), contains('R6_NO_PRACTICE_7D'));
    });

    test('a session older than a week does not count', () {
      final List<Recommendation> out = engine.evaluate(
          input(sessions: <RelaxationSession>[session(daysAgo: 9)]));
      expect(codesOf(out), contains('R6_NO_PRACTICE_7D'));
    });
  });

  group('R7 — assessment freshness', () {
    test('fires when none was ever taken', () {
      expect(codesOf(engine.evaluate(input())), contains('R7_ASSESSMENT_DUE'));
    });

    test('fires again after fourteen days', () {
      final List<Recommendation> out = engine
          .evaluate(input(attempt: attemptWith(ScoreBand.low, daysAgo: 14)));
      expect(codesOf(out), contains('R7_ASSESSMENT_DUE'));
    });

    test('stays quiet within the window', () {
      final List<Recommendation> out = engine
          .evaluate(input(attempt: attemptWith(ScoreBand.low, daysAgo: 3)));
      expect(codesOf(out), isNot(contains('R7_ASSESSMENT_DUE')));
    });
  });

  group('priority', () {
    test('results come back highest priority first', () {
      final List<Recommendation> out = engine.evaluate(input(
        moods: <MoodEntry>[mood(MoodType.stressed, 0)],
        attempt: attemptWith(ScoreBand.high),
      ));
      for (int i = 1; i < out.length; i++) {
        expect(out[i - 1].priority, greaterThanOrEqualTo(out[i].priority));
      }
    });

    test('an assessment result outranks a nudge to practise', () {
      final List<Recommendation> out =
          engine.evaluate(input(attempt: attemptWith(ScoreBand.high)));
      expect(out.first.ruleCode, 'R2_ASSESSMENT_HIGH');
    });

    test('top() returns the same first element as evaluate()', () {
      final RecommendationInput i = input();
      expect(engine.top(i)?.ruleCode, engine.evaluate(i).first.ruleCode);
    });

    test('rule codes are unique within one evaluation', () {
      final List<Recommendation> out = engine.evaluate(input(
        moods: <MoodEntry>[mood(MoodType.sad, 0)],
        attempt: attemptWith(ScoreBand.high),
      ));
      expect(codesOf(out).length, out.length);
    });
  });

  group('reachability', () {

    test('every kind is answered, so a new one cannot default to shown', () {
      for (final RecommendationKind k in RecommendationKind.values) {
        expect(() => Features.allows(k), returnsNormally, reason: k.name);
      }
    });

    test('each kind is allowed exactly when its feature is on', () {
      expect(Features.allows(RecommendationKind.readArticle), Features.tips);
      expect(Features.allows(RecommendationKind.takeAssessment),
          Features.assessments);
      expect(Features.allows(RecommendationKind.bookAppointment),
          Features.counselling);
      expect(Features.allows(RecommendationKind.focusSession), Features.study);
      expect(Features.allows(RecommendationKind.planDeadline), Features.study);
    });

    test('the four that need no feature are always allowed', () {
      for (final RecommendationKind k in <RecommendationKind>[
        RecommendationKind.logMood,
        RecommendationKind.breathing,
        RecommendationKind.grounding,
        RecommendationKind.takeABreak,
      ]) {
        expect(Features.allows(k), isTrue, reason: k.name);
      }
    });

    test('a fresh account is never left with an unreachable suggestion', () {
      final List<Recommendation> raw = engine.evaluate(input());
      expect(codesOf(raw), contains('R11_NO_DEADLINES'));

      final List<Recommendation> shown = raw
          .where((Recommendation r) => Features.allows(r.kind))
          .toList();

      expect(shown, isNotEmpty,
          reason: 'a new student must still get something to do');
      for (final Recommendation r in shown) {
        expect(Features.allows(r.kind), isTrue, reason: r.ruleCode);
      }
    });
  });

  group('explainability', () {
    test('every recommendation carries a reason in both languages', () {
      final List<Recommendation> out = engine.evaluate(input(
        moods: <MoodEntry>[mood(MoodType.sad, 0)],
        attempt: attemptWith(ScoreBand.moderate),
      ));
      expect(out, isNotEmpty);
      for (final Recommendation r in out) {
        expect(r.reason(false).trim(), isNotEmpty, reason: r.ruleCode);
        expect(r.reason(true).trim(), isNotEmpty, reason: r.ruleCode);
        expect(r.ruleCode.trim(), isNotEmpty);
      }
    });
  });
}
