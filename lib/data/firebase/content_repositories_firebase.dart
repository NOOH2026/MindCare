import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/assessment.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/mind_game.dart';
import '../../domain/entities/relaxation.dart';
import '../../domain/repositories/repositories.dart';
import '../seed/assessments_seed.dart';
import '../seed/relaxation_seed.dart';
import 'firestore_refs.dart';

class AssessmentRepositoryFirebase implements AssessmentRepository {
  const AssessmentRepositoryFirebase();

  @override
  Future<List<Assessment>> listAssessments() async => AssessmentsSeed.all();

  @override
  Future<Assessment?> byId(String id) async {
    for (final Assessment a in AssessmentsSeed.all()) {
      if (a.id == id) return a;
    }
    return null;
  }

  @override
  Future<List<AssessmentAttempt>> attemptsForUser(String userId) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.assessmentAttempts, userId);
    sortByDateDesc(rows, 'taken_at');
    return rows.map(_attemptFrom).toList();
  }

  @override
  Future<AssessmentAttempt?> lastAttempt(String userId) async {
    final List<AssessmentAttempt> all = await attemptsForUser(userId);
    return all.isEmpty ? null : all.first;
  }

  @override
  Future<AssessmentAttempt> saveAttempt(AssessmentAttempt attempt) async {
    await db
        .collection(Collections.assessmentAttempts)
        .doc(attempt.id)
        .set(<String, Object?>{
      ...attempt.toMap(),
      'answers': attempt.answers,
    });
    return attempt;
  }

  static AssessmentAttempt _attemptFrom(Map<String, Object?> row) {
    final AssessmentAttempt base = AssessmentAttempt.fromMap(row);
    final Map<String, dynamic> raw =
        (row['answers'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return AssessmentAttempt(
      id: base.id,
      userId: base.userId,
      assessmentId: base.assessmentId,
      totalScore: base.totalScore,
      maxScore: base.maxScore,
      band: base.band,
      takenAt: base.takenAt,
      riskFlagged: base.riskFlagged,
      answers: raw.map(
          (String k, dynamic v) => MapEntry<String, int>(k, (v as num).toInt())),
    );
  }
}

class ChatRepositoryFirebase implements ChatRepository {
  const ChatRepositoryFirebase();

  @override
  Future<List<ChatMessage>> history(String userId) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.chatMessages, userId);
    sortByDateAsc(rows, 'created_at');
    return rows.map(ChatMessage.fromMap).toList();
  }

  @override
  Future<ChatMessage> add(ChatMessage message) async {
    await db
        .collection(Collections.chatMessages)
        .doc(message.id)
        .set(message.toMap());
    return message;
  }

  @override
  Future<void> clear(String userId) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.chatMessages, userId);
    if (rows.isEmpty) return;

    final WriteBatch batch = db.batch();
    for (final Map<String, Object?> row in rows) {
      batch.delete(
          db.collection(Collections.chatMessages).doc(row['id']! as String));
    }
    await batch.commit();
  }
}

class RelaxationRepositoryFirebase implements RelaxationRepository {
  const RelaxationRepositoryFirebase();

  @override
  Future<List<RelaxationExercise>> listExercises() async =>
      RelaxationSeed.all();

  @override
  Future<RelaxationExercise?> exerciseById(String id) async {
    for (final RelaxationExercise e in RelaxationSeed.all()) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  Future<List<RelaxationSession>> sessionsForUser(String userId) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.relaxationSessions, userId);
    sortByDateDesc(rows, 'started_at');
    return rows.map(RelaxationSession.fromMap).toList();
  }

  @override
  Future<RelaxationSession> saveSession(RelaxationSession session) async {
    await db
        .collection(Collections.relaxationSessions)
        .doc(session.id)
        .set(session.toMap());
    return session;
  }
}

class MindGameRepositoryFirebase implements MindGameRepository {
  const MindGameRepositoryFirebase();

  @override
  Future<List<MindGameSession>> sessionsForUser(String userId) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.mindGameSessions, userId);
    sortByDateDesc(rows, 'started_at');
    return rows.map(MindGameSession.fromMap).toList();
  }

  @override
  Future<MindGameSession> saveSession(MindGameSession session) async {
    await db
        .collection(Collections.mindGameSessions)
        .doc(session.id)
        .set(session.toMap());
    return session;
  }
}
