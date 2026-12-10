import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/domain/entities/mind_game.dart';
import 'package:mindcare/domain/services/mind_game_service.dart';

void main() {
  _sequenceTests();

  group('Stroop generation', () {
    test('every round conflicts, across many runs', () {
      const MindGameService service = MindGameService();
      for (int run = 0; run < 200; run++) {
        for (final StroopRound r in service.buildStroopRun()) {
          expect(r.isConflicting, isTrue,
              reason: 'word ${r.wordIndex} drawn in ink ${r.inkIndex}');
        }
      }
    });

    test('ink and word stay inside the palette', () {
      const MindGameService service = MindGameService();
      const int last = MindGameService.stroopColourCount - 1;
      for (final StroopRound r in service.buildStroopRun(rounds: 100)) {
        expect(r.inkIndex, inInclusiveRange(0, last));
        expect(r.wordIndex, inInclusiveRange(0, last));
      }
    });

    test('the correct answer is the ink, never the word', () {
      const StroopRound r = StroopRound(wordIndex: 0, inkIndex: 2);
      expect(r.correctIndex, 2);
      expect(r.isCorrect(2), isTrue);
      expect(r.isCorrect(0), isFalse);
    });

    test('a non-conflicting round is detectable', () {
      const StroopRound r = StroopRound(wordIndex: 1, inkIndex: 1);
      expect(r.isConflicting, isFalse);
    });

    test('the requested number of rounds is produced', () {
      const MindGameService service = MindGameService();
      expect(service.buildStroopRun(rounds: 7).length, 7);
      expect(service.buildStroopRun().length, MindGameService.stroopRounds);
    });

    test('zero or negative rounds yields an empty run, not a crash', () {
      const MindGameService service = MindGameService();
      expect(service.buildStroopRun(rounds: 0), isEmpty);
      expect(service.buildStroopRun(rounds: -3), isEmpty);
    });

    test('every colour appears as ink over a long run', () {
      final MindGameService service = MindGameService(random: Random(7));
      final Set<int> inks = service
          .buildStroopRun(rounds: 400)
          .map((StroopRound r) => r.inkIndex)
          .toSet();
      expect(inks.length, MindGameService.stroopColourCount);
    });

    test('every colour appears as a word over a long run', () {
      final MindGameService service = MindGameService(random: Random(11));
      final Set<int> words = service
          .buildStroopRun(rounds: 400)
          .map((StroopRound r) => r.wordIndex)
          .toSet();
      expect(words.length, MindGameService.stroopColourCount);
    });

    test('a seeded generator repeats exactly', () {
      final List<StroopRound> a =
          MindGameService(random: Random(42)).buildStroopRun();
      final List<StroopRound> b =
          MindGameService(random: Random(42)).buildStroopRun();
      for (int i = 0; i < a.length; i++) {
        expect(a[i].wordIndex, b[i].wordIndex);
        expect(a[i].inkIndex, b[i].inkIndex);
      }
    });
  });

  group('memory board', () {
    test('every symbol appears exactly twice', () {
      final MindGameService service = MindGameService(random: Random(3));
      final List<int> board = service.buildMemoryBoard();
      final Map<int, int> counts = <int, int>{};
      for (final int c in board) {
        counts[c] = (counts[c] ?? 0) + 1;
      }
      expect(counts.length, MindGameService.memoryPairs);
      for (final int n in counts.values) {
        expect(n, 2);
      }
    });

    test('the board holds two cards per pair', () {
      final MindGameService service = MindGameService(random: Random(3));
      expect(service.buildMemoryBoard(pairs: 8).length, 16);
    });

    test('matching positions are detected', () {
      const MindGameService service = MindGameService();
      final List<int> board = <int>[0, 1, 0, 1];
      expect(service.isMatch(board, 0, 2), isTrue);
      expect(service.isMatch(board, 1, 3), isTrue);
      expect(service.isMatch(board, 0, 1), isFalse);
    });

    test('the same card twice is never a match', () {
      const MindGameService service = MindGameService();
      expect(service.isMatch(<int>[0, 0], 0, 0), isFalse);
    });

    test('out-of-range positions return false rather than throwing', () {
      const MindGameService service = MindGameService();
      final List<int> board = <int>[0, 0];
      expect(service.isMatch(board, 0, 5), isFalse);
      expect(service.isMatch(board, -1, 0), isFalse);
    });

    test('the board is shuffled, not returned in generated order', () {
      final MindGameService service = MindGameService(random: Random(5));
      final List<int> generated = <int>[
        for (int i = 0; i < MindGameService.memoryPairs; i++) ...<int>[i, i],
      ];
      bool differed = false;
      for (int i = 0; i < 20; i++) {
        if (!_sameOrder(service.buildMemoryBoard(), generated)) {
          differed = true;
          break;
        }
      }
      expect(differed, isTrue);
    });
  });

  group('grounding', () {
    test('the five steps total fifteen prompts', () {
      expect(MindGameService.groundingCounts, <int>[5, 4, 3, 2, 1]);
      expect(MindGameService.groundingTotal, 15);
    });
  });

  group('scoring', () {
    const MindGameService service = MindGameService();

    test('accuracy is a rounded percentage', () {
      expect(service.accuracyPercent(12, 12), 100);
      expect(service.accuracyPercent(9, 12), 75);
      expect(service.accuracyPercent(0, 12), 0);
    });

    test('a zero total gives zero, not a division by zero', () {
      expect(service.accuracyPercent(0, 0), 0);
      expect(_session(score: 0, total: 0).accuracy, 0);
    });

    test('accuracy on the session matches the service', () {
      expect(_session(score: 6, total: 12).accuracy, 0.5);
    });

    test('a perfect run needs something to have been answered', () {
      expect(_session(score: 12, total: 12).isPerfect, isTrue);
      expect(_session(score: 0, total: 0).isPerfect, isFalse);
    });

    test('an abandoned run is reported as incomplete', () {
      expect(service.summarise(_session(score: 0, total: 0)),
          MindGameOutcome.incomplete);
    });

    test('outcomes rise with accuracy', () {
      expect(service.summarise(_session(score: 12, total: 12)),
          MindGameOutcome.perfect);
      expect(service.summarise(_session(score: 9, total: 12)),
          MindGameOutcome.strong);
      expect(service.summarise(_session(score: 3, total: 12)),
          MindGameOutcome.finished);
    });

    test('no outcome is a negative verdict', () {
      expect(MindGameOutcome.values.length, 4);
      for (final MindGameOutcome o in MindGameOutcome.values) {
        expect(o.name.toLowerCase(),
            isNot(anyOf(contains('fail'), contains('poor'), contains('bad'))));
      }
    });

    test('copyWith replaces only what it is given', () {
      final MindGameSession s = _session(score: 1, total: 12);
      final MindGameSession u = s.copyWith(score: 9);
      expect(u.score, 9);
      expect(u.total, 12);
      expect(u.kind, s.kind);
      expect(u.durationSeconds, s.durationSeconds);
    });
  });

  group('kinds', () {
    test('every game kind is accounted for', () {
      expect(MindGameKind.values.length, 4);
      expect(MindGameKind.values, contains(MindGameKind.sequence));
    });
  });
}

bool _sameOrder(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

MindGameSession _session({required int score, required int total}) =>
    MindGameSession(
      id: 'test',
      userId: 'u1',
      kind: MindGameKind.stroop,
      startedAt: DateTime(2026, 1, 1),
      durationSeconds: 60,
      score: score,
      total: total,
    );

void _sequenceTests() {
  const MindGameService service = MindGameService();

  group('buildSequence', () {
    test('grows by one tile per round', () {
      for (int round = 1; round <= MindGameService.sequenceRounds; round++) {
        expect(
          service.buildSequence(round),
          hasLength(MindGameService.sequenceStartLength + round - 1),
          reason: 'round $round',
        );
      }
    });

    test('never repeats a tile back-to-back, over many runs', () {
      for (int run = 0; run < 200; run++) {
        final List<int> steps = service.buildSequence(8);
        for (int i = 1; i < steps.length; i++) {
          expect(steps[i], isNot(steps[i - 1]),
              reason: 'run $run, position $i of $steps');
        }
      }
    });

    test('every tile is a real board position', () {
      for (final int step in service.buildSequence(8)) {
        expect(step, inInclusiveRange(0, MindGameService.sequenceTiles - 1));
      }
    });

    test('round zero or below yields nothing rather than throwing', () {
      expect(service.buildSequence(0), isEmpty);
      expect(service.buildSequence(-3), isEmpty);
    });
  });

  group('sequenceStillCorrect', () {
    const List<int> target = <int>[2, 0, 3, 1];

    test('accepts a correct prefix, including the empty one', () {
      expect(service.sequenceStillCorrect(target, const <int>[]), isTrue);
      expect(service.sequenceStillCorrect(target, const <int>[2]), isTrue);
      expect(service.sequenceStillCorrect(target, const <int>[2, 0, 3]), isTrue);
      expect(service.sequenceStillCorrect(target, target), isTrue);
    });

    test('rejects a wrong tap at any position', () {
      expect(service.sequenceStillCorrect(target, const <int>[1]), isFalse);
      expect(service.sequenceStillCorrect(target, const <int>[2, 0, 1]), isFalse);
    });

    test('rejects taps past the end', () {
      expect(
        service.sequenceStillCorrect(target, const <int>[2, 0, 3, 1, 0]),
        isFalse,
      );
    });
  });
}
