import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/repositories.dart';
import 'app_database.dart';

class PasswordHasher {
  const PasswordHasher();

  static const int _iterations = 12000;
  static final Random _random = Random.secure();

  static String generateSalt() {
    final List<int> bytes =
        List<int>.generate(16, (_) => _random.nextInt(256));
    return base64Url.encode(bytes);
  }

  static String hash(String password, String salt) {
    List<int> value = utf8.encode('$salt:$password');
    for (int i = 0; i < _iterations; i++) {
      value = sha256.convert(value).bytes;
    }
    return base64Url.encode(value);
  }

  static String encode(String password) {
    final String salt = generateSalt();
    return '$salt\$${hash(password, salt)}';
  }

  static bool verify(String password, String stored) {
    final int sep = stored.indexOf(r'$');
    if (sep <= 0) return false;
    final String salt = stored.substring(0, sep);
    final String expected = stored.substring(sep + 1);
    final String actual = hash(password, salt);

    if (actual.length != expected.length) return false;
    int diff = 0;
    for (int i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }
}

class AuthRepositoryLocal implements AuthRepository {
  AuthRepositoryLocal(this._db);

  final AppDatabase _db;
  static const String _sessionKey = 'mindcare.session.user_id';
  static const Uuid _uuid = Uuid();

  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  @override
  Stream<AppUser?> watchCurrentUser() => _controller.stream;

  @override
  Future<AppUser?> currentUser() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? id = prefs.getString(_sessionKey);
    if (id == null) return null;

    final Database db = await _db.database;
    final List<Map<String, Object?>> rows =
        await db.query('users', where: 'id = ?', whereArgs: <Object?>[id]);
    if (rows.isEmpty) {
      await prefs.remove(_sessionKey);
      return null;
    }

    final AppUser user = AppUser.fromMap(rows.first);
    if (!user.isActive) {
      await prefs.remove(_sessionKey);
      return null;
    }
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final String cleanEmail = email.trim().toLowerCase();
    final Database db = await _db.database;

    final List<Map<String, Object?>> existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: <Object?>[cleanEmail],
    );
    if (existing.isNotEmpty) throw AppException('email_taken');

    final AppUser user = AppUser(
      id: _uuid.v4(),
      name: name.trim(),
      email: cleanEmail,
      role: role,
      createdAt: DateTime.now(),
    );

    await db.insert('users', <String, Object?>{
      ...user.toMap(),
      'password_hash': PasswordHasher.encode(password),
    });

    await _persistSession(user.id);
    _controller.add(user);
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final Database db = await _db.database;
    final List<Map<String, Object?>> rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: <Object?>[email.trim().toLowerCase()],
    );

    if (rows.isEmpty) throw AppException('invalid_credentials');

    final Map<String, Object?> row = rows.first;
    if (!PasswordHasher.verify(password, row['password_hash']! as String)) {
      throw AppException('invalid_credentials');
    }

    final AppUser user = AppUser.fromMap(row);
    if (!user.isActive) throw AppException('account_disabled');

    await _persistSession(user.id);
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _controller.add(null);
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    return;
  }

  @override
  Future<void> deleteAccount(String userId) async {
    final Database db = await _db.database;
    await db.delete('users', where: 'id = ?', whereArgs: <Object?>[userId]);
    await signOut();
  }

  Future<void> _persistSession(String userId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionKey, userId);
  }
}
