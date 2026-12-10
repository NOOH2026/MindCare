import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/config/features.dart';
import '../../domain/entities/mood_entry.dart';
import 'auth_repository_local.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const int _version = 4;
  static const String _fileName = 'mindcare.db';

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  @visibleForTesting
  Future<Database> openInMemory() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final Database db = await databaseFactory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    _db = db;
    return db;
  }

  Future<Database> _open() async {
    String path;

    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWebNoWebWorker;
      return databaseFactory.openDatabase(
        _fileName,
        options: OpenDatabaseOptions(
          version: _version,
          onConfigure: _onConfigure,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
        ),
      );
    }

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final Directory dir = await getApplicationSupportDirectory();
      path = p.join(dir.path, _fileName);
    } else {
      path = p.join(await getDatabasesPath(), _fileName);
    }

    return databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    final Batch batch = db.batch();

    batch.execute('''
      CREATE TABLE users (
        id              TEXT PRIMARY KEY,
        name            TEXT    NOT NULL,
        email           TEXT    NOT NULL UNIQUE,
        password_hash   TEXT    NOT NULL,
        role            TEXT    NOT NULL CHECK (role IN ('student','counsellor','admin')),
        specialization  TEXT,
        is_active       INTEGER NOT NULL DEFAULT 1,
        created_at      TEXT    NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE mood_entries (
        id          TEXT PRIMARY KEY,
        user_id     TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        mood        TEXT NOT NULL CHECK (mood IN ('happy','calm','tired','stressed','anxious','sad')),
        note        TEXT,
        entry_date  TEXT NOT NULL,
        created_at  TEXT NOT NULL,
        UNIQUE (user_id, entry_date)
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_mood_user_date ON mood_entries(user_id, entry_date DESC)');

    batch.execute('''
      CREATE TABLE assessment_attempts (
        id             TEXT PRIMARY KEY,
        user_id        TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        assessment_id  TEXT    NOT NULL,
        total_score    INTEGER NOT NULL,
        max_score      INTEGER NOT NULL,
        band           TEXT    NOT NULL CHECK (band IN ('low','mild','moderate','high')),
        risk_flagged   INTEGER NOT NULL DEFAULT 0,
        taken_at       TEXT    NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_attempt_user ON assessment_attempts(user_id, taken_at DESC)');

    batch.execute('''
      CREATE TABLE assessment_answers (
        id           TEXT PRIMARY KEY,
        attempt_id   TEXT    NOT NULL REFERENCES assessment_attempts(id) ON DELETE CASCADE,
        question_id  TEXT    NOT NULL,
        value        INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE chat_messages (
        id           TEXT PRIMARY KEY,
        user_id      TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        sender       TEXT    NOT NULL CHECK (sender IN ('user','assistant')),
        text         TEXT    NOT NULL,
        intent       TEXT    NOT NULL DEFAULT 'unknown',
        actions      TEXT    NOT NULL DEFAULT '',
        risk_flagged INTEGER NOT NULL DEFAULT 0,
        created_at   TEXT    NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_chat_user ON chat_messages(user_id, created_at)');

    batch.execute('''
      CREATE TABLE relaxation_sessions (
        id                TEXT    PRIMARY KEY,
        user_id           TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        exercise_id       TEXT    NOT NULL,
        seconds_completed INTEGER NOT NULL,
        completed         INTEGER NOT NULL DEFAULT 0,
        started_at        TEXT    NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_session_user ON relaxation_sessions(user_id, started_at DESC)');

    batch.execute('''
      CREATE TABLE appointments (
        id              TEXT PRIMARY KEY,
        student_id      TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        counsellor_id   TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        scheduled_at    TEXT NOT NULL,
        status          TEXT NOT NULL CHECK (status IN ('pending','confirmed','completed','cancelled')),
        reason          TEXT,
        counsellor_note TEXT,
        created_at      TEXT NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_appt_student ON appointments(student_id, scheduled_at DESC)');
    batch.execute(
        'CREATE INDEX idx_appt_counsellor ON appointments(counsellor_id, scheduled_at DESC)');

    batch.execute('''
      CREATE TABLE mood_shares (
        id            TEXT    PRIMARY KEY,
        student_id    TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        counsellor_id TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        active        INTEGER NOT NULL DEFAULT 1,
        granted_at    TEXT    NOT NULL,
        revoked_at    TEXT,
        UNIQUE (student_id, counsellor_id)
      )
    ''');

    _createStudentLifeTables(batch);
    _createJournalTable(batch);
    _createMindGameTable(batch);

    await batch.commit(noResult: true);
    await _seedDemoAccounts(db);
  }

  Future<void> _seedDemoAccounts(Database db) async {
    if (AppConfig.hasRemoteBackend) return;

    const Uuid uuid = Uuid();
    final String now = DateTime.now().toIso8601String();
    final Map<String, String> idByRole = <String, String>{};

    for (final (String name, String email, String role) in enabledDemoAccounts) {
      final String id = uuid.v4();
      idByRole[role] = id;
      await db.insert('users', <String, Object?>{
        'id': id,
        'name': name,
        'email': email,
        'password_hash': PasswordHasher.encode(AppConfig.demoPassword),
        'role': role,
        'specialization': role == 'counsellor' ? 'Student wellbeing' : null,
        'is_active': 1,
        'created_at': now,
      });
    }

    await _seedDemoHistory(db, idByRole['student']!, idByRole['counsellor']);
  }

  static List<(String, String, String)> get enabledDemoAccounts =>
      demoAccounts.where(((String, String, String) a) => switch (a.$3) {
            'counsellor' => Features.counselling,
            'admin' => Features.admin,
            _ => true,
          }).toList();

  Future<void> _seedDemoHistory(
    Database db,
    String studentId,
    String? counsellorId,
  ) async {
    const Uuid uuid = Uuid();
    final DateTime now = DateTime.now();
    final DateTime today = MoodEntry.dayOf(now);
    String at(int daysAgo, {int hour = 9}) =>
        today.subtract(Duration(days: daysAgo)).add(Duration(hours: hour))
            .toIso8601String();

    const List<(int, String, String?)> moods = <(int, String, String?)>[
      (6, 'calm', null),
      (5, 'happy', 'Finished the lab report early for once.'),
      (4, 'stressed', 'Three deadlines landed in the same week.'),
      (3, 'tired', null),
      (2, 'anxious', 'Midterm on Sunday and I have not started.'),
      (1, 'calm', 'Did the breathing exercise before studying.'),
      (0, 'happy', null),
    ];
    for (final (int daysAgo, String mood, String? note) in moods) {
      await db.insert('mood_entries', <String, Object?>{
        'id': uuid.v4(),
        'user_id': studentId,
        'mood': mood,
        'note': note,
        'entry_date':
            MoodEntry.dateKey(today.subtract(Duration(days: daysAgo))),
        'created_at': at(daysAgo, hour: 20),
      });
    }

    const List<(int, int, String, List<int>)> attempts =
        <(int, int, String, List<int>)>[
      (12, 14, 'moderate', <int>[2, 2, 1, 3, 2, 1, 2, 1]),
      (3, 9, 'mild', <int>[1, 1, 1, 2, 1, 1, 1, 1]),
    ];
    for (final (int daysAgo, int score, String band, List<int> answers)
        in attempts) {
      final String attemptId = uuid.v4();
      await db.insert('assessment_attempts', <String, Object?>{
        'id': attemptId,
        'user_id': studentId,
        'assessment_id': 'academic_stress_v1',
        'total_score': score,
        'max_score': 24,
        'band': band,
        'risk_flagged': 0,
        'taken_at': at(daysAgo, hour: 17),
      });
      for (int i = 0; i < answers.length; i++) {
        await db.insert('assessment_answers', <String, Object?>{
          'id': uuid.v4(),
          'attempt_id': attemptId,
          'question_id': 'as${i + 1}',
          'value': answers[i],
        });
      }
    }

    const List<(int, String, int)> sessions = <(int, String, int)>[
      (6, 'box_breathing', 120),
      (5, 'calm_breathing_478', 180),
      (3, 'grounding_54321', 180),
      (2, 'before_exam_reset', 120),
      (1, 'body_scan', 180),
    ];
    for (final (int daysAgo, String exerciseId, int seconds) in sessions) {
      await db.insert('relaxation_sessions', <String, Object?>{
        'id': uuid.v4(),
        'user_id': studentId,
        'exercise_id': exerciseId,
        'seconds_completed': seconds,
        'completed': 1,
        'started_at': at(daysAgo, hour: 14),
      });
    }

    const List<(int, String, String, String)> deadlines =
        <(int, String, String, String)>[
      (2, 'Calculus midterm', 'exam', 'MATH 201'),
      (5, 'Physics lab report', 'assignment', 'PHYS 105'),
      (12, 'Final project presentation', 'presentation', 'CS 492'),
    ];
    for (final (int days, String title, String kind, String course)
        in deadlines) {
      await db.insert('deadlines', <String, Object?>{
        'id': uuid.v4(),
        'user_id': studentId,
        'title': title,
        'kind': kind,
        'course': course,
        'due_at': at(-days, hour: 10),
        'done': 0,
        'created_at': at(7),
      });
    }

    await db.insert('focus_sessions', <String, Object?>{
      'id': uuid.v4(),
      'user_id': studentId,
      'label': 'Physics lab report',
      'planned_minutes': 25,
      'focused_seconds': 1500,
      'completed': 1,
      'started_at': at(2, hour: 16),
    });
    await db.insert('focus_sessions', <String, Object?>{
      'id': uuid.v4(),
      'user_id': studentId,
      'label': 'Reading week 9',
      'planned_minutes': 25,
      'focused_seconds': 640,
      'completed': 0,
      'started_at': at(4, hour: 21),
    });

    for (final (int daysAgo, String habit) in <(int, String)>[
      (2, 'loggedMood'),
      (1, 'loggedMood'),
      (1, 'tookABreak'),
      (0, 'loggedMood'),
      (0, 'sleptEnough'),
      (0, 'focusedOnce'),
    ]) {
      await db.insert('habit_ticks', <String, Object?>{
        'id': uuid.v4(),
        'user_id': studentId,
        'habit': habit,
        'day': MoodEntry.dateKey(today.subtract(Duration(days: daysAgo))),
      });
    }

    if (counsellorId == null) return;

    await db.insert('mood_shares', <String, Object?>{
      'id': uuid.v4(),
      'student_id': studentId,
      'counsellor_id': counsellorId,
      'active': 1,
      'granted_at': at(8),
    });

    await db.insert('appointments', <String, Object?>{
      'id': uuid.v4(),
      'student_id': studentId,
      'counsellor_id': counsellorId,
      'scheduled_at': at(-4, hour: 11),
      'status': 'pending',
      'reason': 'Struggling to keep up this semester.',
      'counsellor_note': null,
      'created_at': at(1),
    });
  }

  static const List<(String, String, String)> demoAccounts =
      <(String, String, String)>[
    ('Demo Student', 'student@demo.local', 'student'),
    ('Demo Counsellor', 'counsellor@demo.local', 'counsellor'),
    ('Demo Administrator', 'admin@demo.local', 'admin'),
  ];

  void _createStudentLifeTables(Batch batch) {
    batch.execute('''
      CREATE TABLE deadlines (
        id         TEXT PRIMARY KEY,
        user_id    TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title      TEXT NOT NULL,
        kind       TEXT NOT NULL CHECK (kind IN ('exam','assignment','project','presentation','other')),
        course     TEXT,
        due_at     TEXT NOT NULL,
        done       INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_deadline_user ON deadlines(user_id, due_at)');

    batch.execute('''
      CREATE TABLE focus_sessions (
        id              TEXT    PRIMARY KEY,
        user_id         TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        label           TEXT,
        planned_minutes INTEGER NOT NULL,
        focused_seconds INTEGER NOT NULL,
        completed       INTEGER NOT NULL DEFAULT 0,
        started_at      TEXT    NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_focus_user ON focus_sessions(user_id, started_at DESC)');

    batch.execute('''
      CREATE TABLE habit_ticks (
        id      TEXT PRIMARY KEY,
        user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        habit   TEXT NOT NULL,
        day     TEXT NOT NULL,
        UNIQUE (user_id, habit, day)
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_habit_user_day ON habit_ticks(user_id, day DESC)');
  }

  Future<void> _onUpgrade(Database db, int from, int to) async {
    final Batch batch = db.batch();
    if (from < 2) _createStudentLifeTables(batch);
    if (from < 3) _createJournalTable(batch);
    if (from < 4) _createMindGameTable(batch);
    await batch.commit(noResult: true);
  }

  void _createJournalTable(Batch batch) {
    batch.execute('''
      CREATE TABLE journal_entries (
        id         TEXT PRIMARY KEY,
        user_id    TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        text       TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_journal_user ON journal_entries(user_id, created_at DESC)');
  }

  void _createMindGameTable(Batch batch) {
    batch.execute('''
      CREATE TABLE mind_game_sessions (
        id               TEXT    PRIMARY KEY,
        user_id          TEXT    NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        kind             TEXT    NOT NULL CHECK (kind IN ('memoryMatch','stroop','grounding','sequence')),
        duration_seconds INTEGER NOT NULL,
        score            INTEGER NOT NULL,
        total            INTEGER NOT NULL,
        started_at       TEXT    NOT NULL
      )
    ''');
    batch.execute(
        'CREATE INDEX idx_mind_game_user ON mind_game_sessions(user_id, started_at DESC)');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  @visibleForTesting
  Future<void> clearAll() async {
    final Database db = await database;
    final Batch batch = db.batch();
    for (final String table in <String>[
      'habit_ticks',
      'focus_sessions',
      'deadlines',
      'mood_shares',
      'appointments',
      'mind_game_sessions',
      'journal_entries',
      'relaxation_sessions',
      'chat_messages',
      'assessment_answers',
      'assessment_attempts',
      'mood_entries',
      'users',
    ]) {
      batch.delete(table);
    }
    await batch.commit(noResult: true);
  }
}
