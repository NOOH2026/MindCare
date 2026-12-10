import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/article.dart';
import '../../domain/entities/assessment.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/mind_game.dart';
import '../../domain/entities/relaxation.dart';
import '../../domain/repositories/repositories.dart';
import '../seed/articles_seed.dart';
import '../seed/assessments_seed.dart';
import '../seed/relaxation_seed.dart';
import 'app_database.dart';

const Uuid _uuid = Uuid();

class AssessmentRepositoryLocal implements AssessmentRepository {
  AssessmentRepositoryLocal(this._db);

  final AppDatabase _db;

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
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'assessment_attempts',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'taken_at DESC',
    );
    return rows.map(AssessmentAttempt.fromMap).toList();
  }

  @override
  Future<AssessmentAttempt?> lastAttempt(String userId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'assessment_attempts',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'taken_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : AssessmentAttempt.fromMap(rows.first);
  }

  @override
  Future<AssessmentAttempt> saveAttempt(AssessmentAttempt attempt) async {
    final Database db = await _db.database;
    await db.transaction((Transaction txn) async {
      await txn.insert('assessment_attempts', attempt.toMap());
      for (final MapEntry<String, int> e in attempt.answers.entries) {
        await txn.insert('assessment_answers', <String, Object?>{
          'id': _uuid.v4(),
          'attempt_id': attempt.id,
          'question_id': e.key,
          'value': e.value,
        });
      }
    });
    return attempt;
  }
}

class ChatRepositoryLocal implements ChatRepository {
  ChatRepositoryLocal(this._db);

  final AppDatabase _db;

  @override
  Future<List<ChatMessage>> history(String userId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'chat_messages',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'created_at ASC',
    );
    return rows.map(ChatMessage.fromMap).toList();
  }

  @override
  Future<ChatMessage> add(ChatMessage message) async {
    final Database db = await _db.database;
    await db.insert('chat_messages', message.toMap());
    return message;
  }

  @override
  Future<void> clear(String userId) async {
    final Database db = await _db.database;
    await db.delete('chat_messages',
        where: 'user_id = ?', whereArgs: <Object?>[userId]);
  }
}

class RelaxationRepositoryLocal implements RelaxationRepository {
  RelaxationRepositoryLocal(this._db);

  final AppDatabase _db;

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
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'relaxation_sessions',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'started_at DESC',
    );
    return rows.map(RelaxationSession.fromMap).toList();
  }

  @override
  Future<RelaxationSession> saveSession(RelaxationSession session) async {
    final Database db = await _db.database;
    await db.insert('relaxation_sessions', session.toMap());
    return session;
  }
}

class MindGameRepositoryLocal implements MindGameRepository {
  MindGameRepositoryLocal(this._db);

  final AppDatabase _db;

  @override
  Future<List<MindGameSession>> sessionsForUser(String userId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'mind_game_sessions',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'started_at DESC',
    );
    return rows.map(MindGameSession.fromMap).toList();
  }

  @override
  Future<MindGameSession> saveSession(MindGameSession session) async {
    final Database db = await _db.database;
    await db.insert('mind_game_sessions', session.toMap());
    return session;
  }
}

class LibraryRepositoryLocal implements LibraryRepository {
  const LibraryRepositoryLocal();

  @override
  Future<List<Article>> listArticles({ArticleCategory? category}) async {
    final List<Article> all = ArticlesSeed.all();
    if (category == null) return all;
    return all.where((Article a) => a.category == category).toList();
  }

  @override
  Future<Article?> articleById(String id) async {
    for (final Article a in ArticlesSeed.all()) {
      if (a.id == id) return a;
    }
    return null;
  }
}
