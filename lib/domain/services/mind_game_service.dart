import 'dart:math';

import '../entities/mind_game.dart';

class MindGameService {
  const MindGameService({this.random});

  final Random? random;

  Random get _rng => random ?? Random();

  static const int stroopColourCount = 4;

  static const int stroopRounds = 12;

  static const int memoryPairs = 6;

  static const List<int> groundingCounts = <int>[5, 4, 3, 2, 1];

  static int get groundingTotal =>
      groundingCounts.fold(0, (int a, int b) => a + b);

  static const int sequenceTiles = 4;

  static const int sequenceStartLength = 2;

  static const int sequenceRounds = 8;

  List<int> buildSequence(int round) {
    final int length = sequenceStartLength + (round - 1);
    if (round <= 0 || length <= 0) return const <int>[];

    final List<int> steps = <int>[];
    for (int i = 0; i < length; i++) {
      int next = _rng.nextInt(sequenceTiles);
      if (steps.isNotEmpty && next == steps.last) {
        next = (next + 1 + _rng.nextInt(sequenceTiles - 1)) % sequenceTiles;
      }
      steps.add(next);
    }
    return steps;
  }

  bool sequenceStillCorrect(List<int> sequence, List<int> taps) {
    if (taps.length > sequence.length) return false;
    for (int i = 0; i < taps.length; i++) {
      if (taps[i] != sequence[i]) return false;
    }
    return true;
  }

  List<StroopRound> buildStroopRun({int rounds = stroopRounds}) {
    if (rounds <= 0) return const <StroopRound>[];

    return List<StroopRound>.generate(rounds, (_) {
      final int word = _rng.nextInt(stroopColourCount);
      final int offset = _rng.nextInt(stroopColourCount - 1);
      final int ink = offset >= word ? offset + 1 : offset;
      return StroopRound(wordIndex: word, inkIndex: ink);
    });
  }

  List<int> buildMemoryBoard({int pairs = memoryPairs}) {
    final List<int> cards = <int>[
      for (int i = 0; i < pairs; i++) ...<int>[i, i],
    ];
    cards.shuffle(_rng);
    return cards;
  }

  bool isMatch(List<int> board, int a, int b) {
    if (a == b) return false;
    if (a < 0 || b < 0 || a >= board.length || b >= board.length) return false;
    return board[a] == board[b];
  }

  int accuracyPercent(int score, int total) =>
      total == 0 ? 0 : ((score / total) * 100).round();

  MindGameOutcome summarise(MindGameSession session) {
    final int pct = accuracyPercent(session.score, session.total);
    if (session.total == 0) return MindGameOutcome.incomplete;
    if (pct == 100) return MindGameOutcome.perfect;
    if (pct >= 70) return MindGameOutcome.strong;
    return MindGameOutcome.finished;
  }
}

enum MindGameOutcome { perfect, strong, finished, incomplete }
