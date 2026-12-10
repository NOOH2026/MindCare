import 'package:sqflite/sqflite.dart';

import '../../domain/entities/mood_entry.dart';
import '../../domain/repositories/repositories.dart';
import 'app_database.dart';

class MoodRepositoryLocal implements MoodRepository {
  MoodRepositoryLocal(this._db);

  final AppDatabase _db;

  @override
  Future<List<MoodEntry>> listForUser(String userId, {int? limitDays}) async {
    final Database db = await _db.database;

    String where = 'user_id = ?';
    final List<Object?> args = <Object?>[userId];

    if (limitDays != null) {
      final DateTime from = MoodEntry.dayOf(
        DateTime.now().subtract(Duration(days: limitDays - 1)),
      );
      where += ' AND entry_date >= ?';
      args.add(MoodEntry.dateKey(from));
    }

    final List<Map<String, Object?>> rows = await db.query(
      'mood_entries',
      where: where,
      whereArgs: args,
      orderBy: 'entry_date DESC',
    );
    return rows.map(MoodEntry.fromMap).toList();
  }

  @override
  Future<MoodEntry?> entryForDay(String userId, DateTime day) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'mood_entries',
      where: 'user_id = ? AND entry_date = ?',
      whereArgs: <Object?>[userId, MoodEntry.dateKey(day)],
      limit: 1,
    );
    return rows.isEmpty ? null : MoodEntry.fromMap(rows.first);
  }

  @override
  Future<MoodEntry> upsert(MoodEntry entry) async {
    final Database db = await _db.database;
    await db.insert(
      'mood_entries',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry;
  }

  @override
  Future<void> delete(String entryId) async {
    final Database db = await _db.database;
    await db.delete('mood_entries', where: 'id = ?', whereArgs: <Object?>[entryId]);
  }

  @override
  Future<List<MoodEntry>> listSharedWithCounsellor({
    required String counsellorId,
    required String studentId,
  }) async {
    final Database db = await _db.database;

    final List<Map<String, Object?>> share = await db.query(
      'mood_shares',
      where: 'student_id = ? AND counsellor_id = ? AND active = 1',
      whereArgs: <Object?>[studentId, counsellorId],
      limit: 1,
    );
    if (share.isEmpty) return const <MoodEntry>[];

    final List<Map<String, Object?>> rows = await db.query(
      'mood_entries',
      where: 'user_id = ?',
      whereArgs: <Object?>[studentId],
      orderBy: 'entry_date DESC',
      limit: 60,
    );
    return rows.map(MoodEntry.fromMap).toList();
  }
}
