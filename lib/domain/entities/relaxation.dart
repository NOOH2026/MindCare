enum RelaxationKind { breathing, mindfulness, grounding }

class BreathPhase {
  const BreathPhase({required this.labelKey, required this.seconds});

  final String labelKey;
  final int seconds;
}

class RelaxationExercise {
  const RelaxationExercise({
    required this.id,
    required this.kind,
    required this.titleEn,
    required this.titleAr,
    required this.bodyEn,
    required this.bodyAr,
    required this.durationSeconds,
    this.pattern = const <BreathPhase>[],
    this.steps = const <String>[],
    this.stepsAr = const <String>[],
  });

  final String id;
  final RelaxationKind kind;
  final String titleEn;
  final String titleAr;
  final String bodyEn;
  final String bodyAr;
  final int durationSeconds;

  final List<BreathPhase> pattern;

  final List<String> steps;
  final List<String> stepsAr;

  int get cycleSeconds =>
      pattern.fold<int>(0, (int s, BreathPhase p) => s + p.seconds);
}

class RelaxationSession {
  const RelaxationSession({
    required this.id,
    required this.userId,
    required this.exerciseId,
    required this.startedAt,
    required this.secondsCompleted,
    required this.completed,
  });

  final String id;
  final String userId;
  final String exerciseId;
  final DateTime startedAt;
  final int secondsCompleted;
  final bool completed;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'exercise_id': exerciseId,
        'started_at': startedAt.toIso8601String(),
        'seconds_completed': secondsCompleted,
        'completed': completed ? 1 : 0,
      };

  factory RelaxationSession.fromMap(Map<String, Object?> map) =>
      RelaxationSession(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        exerciseId: map['exercise_id']! as String,
        startedAt: DateTime.parse(map['started_at']! as String),
        secondsCompleted: map['seconds_completed']! as int,
        completed: (map['completed'] as int? ?? 0) == 1,
      );
}
