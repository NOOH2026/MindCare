import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/mood_entry.dart';
import '../../domain/repositories/repositories.dart';
import 'firestore_refs.dart';

class MoodRepositoryFirebase implements MoodRepository {
  const MoodRepositoryFirebase();

  @override
  Future<List<MoodEntry>> listForUser(String userId, {int? limitDays}) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.moodEntries, userId);

    if (limitDays != null) {
      final String from = MoodEntry.dateKey(
        MoodEntry.dayOf(DateTime.now().subtract(Duration(days: limitDays - 1))),
      );
      rows.removeWhere(
          (Map<String, Object?> r) => (r['entry_date']! as String).compareTo(from) < 0);
    }

    sortByDateDesc(rows, 'entry_date');
    return rows.map(MoodEntry.fromMap).toList();
  }

  @override
  Future<MoodEntry?> entryForDay(String userId, DateTime day) async {
    final DocumentSnapshot<Map<String, dynamic>> doc = await db
        .collection(Collections.moodEntries)
        .doc(_dayId(userId, day))
        .get();
    final Map<String, dynamic>? data = doc.data();
    return data == null ? null : MoodEntry.fromMap(data);
  }

  @override
  Future<MoodEntry> upsert(MoodEntry entry) async {
    final String id = _dayId(entry.userId, entry.entryDate);
    final Map<String, Object?> data = <String, Object?>{
      ...entry.toMap(),
      'id': id,
    };
    await db.collection(Collections.moodEntries).doc(id).set(data);
    return MoodEntry.fromMap(data);
  }

  @override
  Future<void> delete(String entryId) async {
    await db.collection(Collections.moodEntries).doc(entryId).delete();
  }

  @override
  Future<List<MoodEntry>> listSharedWithCounsellor({
    required String counsellorId,
    required String studentId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> share = await db
        .collection(Collections.moodShares)
        .doc(shareId(studentId, counsellorId))
        .get();

    final Map<String, dynamic>? data = share.data();
    if (data == null || (data['active'] as int? ?? 0) != 1) {
      return const <MoodEntry>[];
    }

    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.moodEntries, studentId);
    sortByDateDesc(rows, 'entry_date');
    return rows.take(60).map(MoodEntry.fromMap).toList();
  }

  static String _dayId(String userId, DateTime day) =>
      '${userId}_${MoodEntry.dateKey(day)}';
}
