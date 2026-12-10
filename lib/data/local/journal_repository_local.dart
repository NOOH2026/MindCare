import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/repositories.dart';
import 'app_database.dart';

class JournalRepositoryLocal implements JournalRepository {
  JournalRepositoryLocal(this._db);

  static const Uuid _uuid = Uuid();
  final AppDatabase _db;

  @override
  Future<List<JournalEntry>> listForUser(String userId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'journal_entries',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'created_at DESC, rowid DESC',
    );
    return rows.map(JournalEntry.fromMap).toList();
  }

  @override
  Future<JournalEntry> add(String userId, String text) async {
    final Database db = await _db.database;
    final JournalEntry entry = JournalEntry(
      id: _uuid.v4(),
      userId: userId,
      text: text.trim(),
      createdAt: DateTime.now(),
    );
    await db.insert('journal_entries', entry.toMap());
    return entry;
  }

  @override
  Future<void> update(String entryId, String text) async {
    final Database db = await _db.database;
    await db.update(
      'journal_entries',
      <String, Object?>{'text': text.trim()},
      where: 'id = ?',
      whereArgs: <Object?>[entryId],
    );
  }

  @override
  Future<void> delete(String entryId) async {
    final Database db = await _db.database;
    await db.delete(
      'journal_entries',
      where: 'id = ?',
      whereArgs: <Object?>[entryId],
    );
  }
}
