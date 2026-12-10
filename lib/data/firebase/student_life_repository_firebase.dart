import '../../domain/entities/student_life.dart';
import '../local/student_life_repository_local.dart' show StudentLifeRepository;
import 'firestore_refs.dart';

class StudentLifeRepositoryFirebase implements StudentLifeRepository {
  const StudentLifeRepositoryFirebase();

  @override
  Future<List<Deadline>> deadlines(
    String userId, {
    bool includeDone = false,
  }) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.deadlines, userId);
    if (!includeDone) {
      rows.removeWhere((Map<String, Object?> r) => (r['done'] as int? ?? 0) == 1);
    }
    sortByDateAsc(rows, 'due_at');
    return rows.map(Deadline.fromMap).toList();
  }

  @override
  Future<Deadline> saveDeadline(Deadline deadline) async {
    await db
        .collection(Collections.deadlines)
        .doc(deadline.id)
        .set(deadline.toMap());
    return deadline;
  }

  @override
  Future<void> setDeadlineDone(String id, bool done) async {
    await db
        .collection(Collections.deadlines)
        .doc(id)
        .update(<String, Object?>{'done': done ? 1 : 0});
  }

  @override
  Future<void> deleteDeadline(String id) async {
    await db.collection(Collections.deadlines).doc(id).delete();
  }

  @override
  Future<List<FocusSession>> focusSessions(
    String userId, {
    int? lastDays,
  }) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.focusSessions, userId);

    if (lastDays != null) {
      final String from = DateTime.now()
          .subtract(Duration(days: lastDays))
          .toIso8601String();
      rows.removeWhere(
          (Map<String, Object?> r) => (r['started_at']! as String).compareTo(from) < 0);
    }

    sortByDateDesc(rows, 'started_at');
    return rows.map(FocusSession.fromMap).toList();
  }

  @override
  Future<FocusSession> saveFocusSession(FocusSession session) async {
    await db
        .collection(Collections.focusSessions)
        .doc(session.id)
        .set(session.toMap());
    return session;
  }

  @override
  Future<Set<DailyHabit>> habitsForDay(String userId, DateTime day) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.habitTicks, userId);
    final String key = HabitTick.dayKey(day);

    return rows
        .where((Map<String, Object?> r) => r['day'] == key)
        .map((Map<String, Object?> r) =>
            DailyHabit.fromName(r['habit']! as String))
        .toSet();
  }

  @override
  Future<void> toggleHabit(
    String userId,
    DailyHabit habit,
    DateTime day,
  ) async {
    final String key = HabitTick.dayKey(day);
    final String id = '${userId}_${habit.name}_$key';
    final docRef = db.collection(Collections.habitTicks).doc(id);

    if ((await docRef.get()).exists) {
      await docRef.delete();
      return;
    }

    await docRef.set(<String, Object?>{
      'id': id,
      'user_id': userId,
      'habit': habit.name,
      'day': key,
    });
  }

  @override
  Future<List<DateTime>> habitDays(
    String userId, {
    int lastDays = 60,
  }) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.habitTicks, userId);
    final String from = HabitTick.dayKey(
      DateTime.now().subtract(Duration(days: lastDays - 1)),
    );

    final Set<String> days = rows
        .map((Map<String, Object?> r) => r['day']! as String)
        .where((String d) => d.compareTo(from) >= 0)
        .toSet();

    final List<String> sorted = days.toList()
      ..sort((String a, String b) => b.compareTo(a));
    return sorted.map(DateTime.parse).toList();
  }
}
