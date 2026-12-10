import 'package:cloud_firestore/cloud_firestore.dart';

class Collections {
  const Collections._();

  static const String users = 'users';
  static const String moodEntries = 'mood_entries';
  static const String journalEntries = 'journal_entries';
  static const String assessmentAttempts = 'assessment_attempts';
  static const String chatMessages = 'chat_messages';
  static const String relaxationSessions = 'relaxation_sessions';
  static const String mindGameSessions = 'mind_game_sessions';
  static const String appointments = 'appointments';
  static const String moodShares = 'mood_shares';
  static const String deadlines = 'deadlines';
  static const String focusSessions = 'focus_sessions';
  static const String habitTicks = 'habit_ticks';

  static const List<String> ownedByUser = <String>[
    moodEntries,
    journalEntries,
    assessmentAttempts,
    chatMessages,
    relaxationSessions,
    mindGameSessions,
    deadlines,
    focusSessions,
    habitTicks,
  ];
}

FirebaseFirestore get db => FirebaseFirestore.instance;

String shareId(String studentId, String counsellorId) =>
    '${studentId}_$counsellorId';

Future<List<Map<String, Object?>>> docsForUser(
  String collection,
  String userId, {
  String field = 'user_id',
}) async {
  final QuerySnapshot<Map<String, dynamic>> snap = await db
      .collection(collection)
      .where(field, isEqualTo: userId)
      .get();
  return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) => d.data()).toList();
}

void sortByDateDesc(List<Map<String, Object?>> rows, String field) {
  rows.sort((Map<String, Object?> a, Map<String, Object?> b) =>
      ((b[field] as String?) ?? '').compareTo((a[field] as String?) ?? ''));
}

void sortByDateAsc(List<Map<String, Object?>> rows, String field) {
  rows.sort((Map<String, Object?> a, Map<String, Object?> b) =>
      ((a[field] as String?) ?? '').compareTo((b[field] as String?) ?? ''));
}
