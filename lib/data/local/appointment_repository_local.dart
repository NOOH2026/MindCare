import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/repositories.dart';
import 'app_database.dart';

class AppointmentRepositoryLocal implements AppointmentRepository {
  AppointmentRepositoryLocal(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  @override
  Future<List<AppUser>> listCounsellors() async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      where: 'role = ? AND is_active = 1',
      whereArgs: <Object?>[UserRole.counsellor.name],
      orderBy: 'name ASC',
    );
    return rows.map(AppUser.fromMap).toList();
  }

  @override
  Future<List<Appointment>> forStudent(String studentId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'appointments',
      where: 'student_id = ?',
      whereArgs: <Object?>[studentId],
      orderBy: 'scheduled_at DESC',
    );
    return rows.map(Appointment.fromMap).toList();
  }

  @override
  Future<List<Appointment>> forCounsellor(String counsellorId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'appointments',
      where: 'counsellor_id = ?',
      whereArgs: <Object?>[counsellorId],
      orderBy: 'scheduled_at DESC',
    );
    return rows.map(Appointment.fromMap).toList();
  }

  @override
  Future<Appointment> book(Appointment appointment) async {
    final Database db = await _db.database;
    await db.insert('appointments', appointment.toMap());
    return appointment;
  }

  @override
  Future<Appointment> updateStatus(String id, AppointmentStatus status) async {
    final Database db = await _db.database;
    await db.update(
      'appointments',
      <String, Object?>{'status': status.name},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    final List<Map<String, Object?>> rows = await db.query('appointments',
        where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    if (rows.isEmpty) throw AppException('not_found');
    return Appointment.fromMap(rows.first);
  }

  @override
  Future<Appointment> addCounsellorNote(String id, String note) async {
    final Database db = await _db.database;
    await db.update(
      'appointments',
      <String, Object?>{'counsellor_note': note},
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
    final List<Map<String, Object?>> rows = await db.query('appointments',
        where: 'id = ?', whereArgs: <Object?>[id], limit: 1);
    if (rows.isEmpty) throw AppException('not_found');
    return Appointment.fromMap(rows.first);
  }

  @override
  Future<List<AppUser>> studentsSharingWith(String counsellorId) async {
    final Database db = await _db.database;

    final List<Map<String, Object?>> rows = await db.rawQuery('''
      SELECT u.* FROM users u
      INNER JOIN mood_shares s ON s.student_id = u.id
      WHERE s.counsellor_id = ? AND s.active = 1
      ORDER BY u.name ASC
    ''', <Object?>[counsellorId]);

    return rows.map(AppUser.fromMap).toList();
  }

  @override
  Future<MoodShare?> shareBetween(
      String studentId, String counsellorId) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'mood_shares',
      where: 'student_id = ? AND counsellor_id = ?',
      whereArgs: <Object?>[studentId, counsellorId],
      limit: 1,
    );
    return rows.isEmpty ? null : MoodShare.fromMap(rows.first);
  }

  @override
  Future<void> setShare({
    required String studentId,
    required String counsellorId,
    required bool active,
  }) async {
    final Database db = await _db.database;
    final MoodShare? existing = await shareBetween(studentId, counsellorId);
    final DateTime now = DateTime.now();

    if (existing == null) {
      await db.insert(
        'mood_shares',
        MoodShare(
          id: _uuid.v4(),
          studentId: studentId,
          counsellorId: counsellorId,
          grantedAt: now,
          active: active,
        ).toMap(),
      );
      return;
    }

    await db.update(
      'mood_shares',
      <String, Object?>{
        'active': active ? 1 : 0,
        'revoked_at': active ? null : now.toIso8601String(),
        if (active) 'granted_at': now.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[existing.id],
    );
  }
}

class AdminRepositoryLocal implements AdminRepository {
  AdminRepositoryLocal(this._db);

  final AppDatabase _db;

  @override
  Future<List<AppUser>> listUsers() async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      columns: <String>[
        'id', 'name', 'email', 'role', 'specialization', 'is_active', 'created_at',
      ],
      orderBy: 'role ASC, name ASC',
    );
    return rows.map(AppUser.fromMap).toList();
  }

  @override
  Future<void> setActive(String userId, bool active) async {
    final Database db = await _db.database;
    await db.update(
      'users',
      <String, Object?>{'is_active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
  }
}
