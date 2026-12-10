import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/repositories.dart';
import 'firestore_refs.dart';

class JournalRepositoryFirebase implements JournalRepository {
  const JournalRepositoryFirebase();

  @override
  Future<List<JournalEntry>> listForUser(String userId) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.journalEntries, userId);
    sortByDateDesc(rows, 'created_at');
    return rows.map(JournalEntry.fromMap).toList();
  }

  @override
  Future<JournalEntry> add(String userId, String text) async {
    final String id =
        db.collection(Collections.journalEntries).doc().id;
    final JournalEntry entry = JournalEntry(
      id: id,
      userId: userId,
      text: text,
      createdAt: DateTime.now(),
    );
    await db
        .collection(Collections.journalEntries)
        .doc(id)
        .set(entry.toMap());
    return entry;
  }

  @override
  Future<void> update(String entryId, String text) async {
    await db
        .collection(Collections.journalEntries)
        .doc(entryId)
        .update(<String, Object?>{'text': text});
  }

  @override
  Future<void> delete(String entryId) async {
    await db.collection(Collections.journalEntries).doc(entryId).delete();
  }
}
