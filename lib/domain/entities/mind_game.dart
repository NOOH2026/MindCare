enum MindGameKind {
  memoryMatch,

  stroop,

  grounding,

  sequence,
}

class MindGameSession {
  const MindGameSession({
    required this.id,
    required this.userId,
    required this.kind,
    required this.startedAt,
    required this.durationSeconds,
    required this.score,
    required this.total,
  });

  final String id;
  final String userId;
  final MindGameKind kind;
  final DateTime startedAt;
  final int durationSeconds;

  final int score;

  final int total;

  double get accuracy => total == 0 ? 0 : score / total;

  bool get isPerfect => total > 0 && score == total;

  MindGameSession copyWith({int? score, int? durationSeconds}) =>
      MindGameSession(
        id: id,
        userId: userId,
        kind: kind,
        startedAt: startedAt,
        durationSeconds: durationSeconds ?? this.durationSeconds,
        score: score ?? this.score,
        total: total,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'kind': kind.name,
        'started_at': startedAt.toIso8601String(),
        'duration_seconds': durationSeconds,
        'score': score,
        'total': total,
      };

  factory MindGameSession.fromMap(Map<String, Object?> map) => MindGameSession(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        kind: kindFromName(map['kind']! as String),
        startedAt: DateTime.parse(map['started_at']! as String),
        durationSeconds: (map['duration_seconds']! as num).toInt(),
        score: (map['score']! as num).toInt(),
        total: (map['total']! as num).toInt(),
      );

  static MindGameKind kindFromName(String name) => MindGameKind.values
      .firstWhere((MindGameKind k) => k.name == name,
          orElse: () => MindGameKind.memoryMatch);
}

class StroopRound {
  const StroopRound({required this.wordIndex, required this.inkIndex});

  final int wordIndex;

  final int inkIndex;

  bool get isConflicting => wordIndex != inkIndex;

  int get correctIndex => inkIndex;

  bool isCorrect(int answerIndex) => answerIndex == correctIndex;
}
