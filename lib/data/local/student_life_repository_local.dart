import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/student_life.dart';
import 'app_database.dart';

abstract class StudentLifeRepository {
  Future<List<Deadline>> deadlines(String userId, {bool includeDone = false});
  Future<Deadline> saveDeadline(Deadline deadline);
  Future<void> setDeadlineDone(String id, bool done);
  Future<void> deleteDeadline(String id);

  Future<List<FocusSession>> focusSessions(String userId, {int? lastDays});
  Future<FocusSession> saveFocusSession(FocusSession session);

  Future<Set<DailyHabit>> habitsForDay(String userId, DateTime day);
  Future<void> toggleHabit(String userId, DailyHabit habit, DateTime day);
  Future<List<DateTime>> habitDays(String userId, {int lastDays = 60});
}

class StudentLifeRepositoryLocal implements StudentLifeRepository {
  StudentLifeRepositoryLocal(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  @override
  Future<List<Deadline>> deadlines(
    String userId, {
    bool includeDone = false,
  }) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'deadlines',
      where: includeDone ? 'user_id = ?' : 'user_id = ? AND done = 0',
      whereArgs: <Object?>[userId],
      orderBy: 'due_at ASC',
    );
    return rows.map(Deadline.fromMap).toList();
  }

  @override
  Future<Deadline> saveDeadline(Deadline deadline) async {
    final Database db = await _db.database;
    await db.insert(
      'deadlines',
      deadline.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return deadline;
  }

  @override
  Future<void> setDeadlineDone(String id, bool done) async {
    final Database db = await _db.database;
    await db.update(
      'deadlines',
      <String, Object?>{'done': done ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  @override
  Future<void> deleteDeadline(String id) async {
    final Database db = await _db.database;
    await db.delete('deadlines', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  @override
  Future<List<FocusSession>> focusSessions(
    String userId, {
    int? lastDays,
  }) async {
    final Database db = await _db.database;

    String where = 'user_id = ?';
    final List<Object?> args = <Object?>[userId];

    if (lastDays != null) {
      final DateTime from = DateTime.now().subtract(Duration(days: lastDays));
      where += ' AND started_at >= ?';
      args.add(from.toIso8601String());
    }

    final List<Map<String, Object?>> rows = await db.query(
      'focus_sessions',
      where: where,
      whereArgs: args,
      orderBy: 'started_at DESC',
    );
    return rows.map(FocusSession.fromMap).toList();
  }

  @override
  Future<FocusSession> saveFocusSession(FocusSession session) async {
    final Database db = await _db.database;
    await db.insert('focus_sessions', session.toMap());
    return session;
  }

  @override
  Future<Set<DailyHabit>> habitsForDay(String userId, DateTime day) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'habit_ticks',
      where: 'user_id = ? AND day = ?',
      whereArgs: <Object?>[userId, HabitTick.dayKey(day)],
    );
    return rows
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
    final Database db = await _db.database;
    final String key = HabitTick.dayKey(day);

    final int removed = await db.delete(
      'habit_ticks',
      where: 'user_id = ? AND habit = ? AND day = ?',
      whereArgs: <Object?>[userId, habit.name, key],
    );

    if (removed == 0) {
      await db.insert('habit_ticks', <String, Object?>{
        'id': _uuid.v4(),
        'user_id': userId,
        'habit': habit.name,
        'day': key,
      });
    }
  }

  @override
  Future<List<DateTime>> habitDays(
    String userId, {
    int lastDays = 60,
  }) async {
    final Database db = await _db.database;
    final DateTime from =
        DateTime.now().subtract(Duration(days: lastDays - 1));

    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT DISTINCT day FROM habit_ticks
      WHERE user_id = ? AND day >= ?
      ORDER BY day DESC
    ''', <Object?>[userId, HabitTick.dayKey(from)]);

    return rows
        .map((Map<String, Object?> r) => DateTime.parse(r['day']! as String))
        .toList();
  }
}
