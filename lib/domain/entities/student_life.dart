enum DeadlineKind {
  exam,
  assignment,
  project,
  presentation,
  other;

  static DeadlineKind fromName(String value) => DeadlineKind.values.firstWhere(
        (DeadlineKind k) => k.name == value,
        orElse: () => DeadlineKind.other,
      );
}

class Deadline {
  const Deadline({
    required this.id,
    required this.userId,
    required this.title,
    required this.kind,
    required this.dueAt,
    required this.createdAt,
    this.course,
    this.done = false,
  });

  final String id;
  final String userId;
  final String title;
  final DeadlineKind kind;
  final DateTime dueAt;
  final DateTime createdAt;
  final String? course;
  final bool done;

  int daysLeft([DateTime? now]) {
    final DateTime today = _day(now ?? DateTime.now());
    return _day(dueAt).difference(today).inDays;
  }

  bool isPastAt([DateTime? now]) => daysLeft(now) < 0;
  bool isTodayAt([DateTime? now]) => daysLeft(now) == 0;

  bool isSoonAt([DateTime? now]) {
    final int d = daysLeft(now);
    return d >= 0 && d <= 7;
  }

  bool get isPast => isPastAt();
  bool get isToday => isTodayAt();
  bool get isSoon => isSoonAt();

  Deadline copyWith({bool? done}) => Deadline(
        id: id,
        userId: userId,
        title: title,
        kind: kind,
        dueAt: dueAt,
        createdAt: createdAt,
        course: course,
        done: done ?? this.done,
      );

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'title': title,
        'kind': kind.name,
        'due_at': dueAt.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'course': course,
        'done': done ? 1 : 0,
      };

  factory Deadline.fromMap(Map<String, Object?> map) => Deadline(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        title: map['title']! as String,
        kind: DeadlineKind.fromName(map['kind']! as String),
        dueAt: DateTime.parse(map['due_at']! as String),
        createdAt: DateTime.parse(map['created_at']! as String),
        course: map['course'] as String?,
        done: (map['done'] as int? ?? 0) == 1,
      );
}

class FocusSession {
  const FocusSession({
    required this.id,
    required this.userId,
    required this.startedAt,
    required this.plannedMinutes,
    required this.focusedSeconds,
    required this.completed,
    this.label,
  });

  final String id;
  final String userId;
  final DateTime startedAt;
  final int plannedMinutes;
  final int focusedSeconds;
  final bool completed;

  final String? label;

  int get focusedMinutes => focusedSeconds ~/ 60;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'started_at': startedAt.toIso8601String(),
        'planned_minutes': plannedMinutes,
        'focused_seconds': focusedSeconds,
        'completed': completed ? 1 : 0,
        'label': label,
      };

  factory FocusSession.fromMap(Map<String, Object?> map) => FocusSession(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        startedAt: DateTime.parse(map['started_at']! as String),
        plannedMinutes: map['planned_minutes']! as int,
        focusedSeconds: map['focused_seconds']! as int,
        completed: (map['completed'] as int? ?? 0) == 1,
        label: map['label'] as String?,
      );
}

enum DailyHabit {
  loggedMood,
  sleptEnough,
  tookABreak,
  moved,
  focusedOnce,
  reachedOut;

  static DailyHabit fromName(String value) => DailyHabit.values.firstWhere(
        (DailyHabit h) => h.name == value,
        orElse: () => DailyHabit.tookABreak,
      );
}

class HabitTick {
  const HabitTick({
    required this.id,
    required this.userId,
    required this.habit,
    required this.day,
  });

  final String id;
  final String userId;
  final DailyHabit habit;

  final DateTime day;

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'habit': habit.name,
        'day': dayKey(day),
      };

  factory HabitTick.fromMap(Map<String, Object?> map) => HabitTick(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        habit: DailyHabit.fromName(map['habit']! as String),
        day: DateTime.parse(map['day']! as String),
      );
}
