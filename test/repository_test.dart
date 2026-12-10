import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:mindcare/core/config/app_config.dart';
import 'package:mindcare/core/config/features.dart';
import 'package:mindcare/data/local/app_database.dart';
import 'package:mindcare/data/local/appointment_repository_local.dart';
import 'package:mindcare/data/local/auth_repository_local.dart';
import 'package:mindcare/data/local/content_repositories_local.dart';
import 'package:mindcare/data/local/journal_repository_local.dart';
import 'package:mindcare/data/local/mood_repository_local.dart';
import 'package:mindcare/domain/entities/app_user.dart';
import 'package:mindcare/domain/entities/appointment.dart';
import 'package:mindcare/domain/entities/journal_entry.dart';
import 'package:mindcare/domain/entities/mind_game.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/domain/repositories/repositories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late AuthRepositoryLocal auth;
  late MoodRepositoryLocal moods;
  late AppointmentRepositoryLocal appts;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    db = AppDatabase.instance;
    await db.openInMemory();
    await db.clearAll();
    auth = AuthRepositoryLocal(db);
    moods = MoodRepositoryLocal(db);
    appts = AppointmentRepositoryLocal(db);
  });

  tearDown(() async => db.close());

  Future<AppUser> makeStudent(String email) => auth.signUp(
        name: 'Student $email',
        email: email,
        password: 'password123',
        role: UserRole.student,
      );

  Future<AppUser> makeCounsellor(String email) => auth.signUp(
        name: 'Counsellor $email',
        email: email,
        password: 'password123',
        role: UserRole.counsellor,
      );

  MoodEntry entry(String userId, MoodType m, int daysAgo, {String? note}) {
    final DateTime day =
        MoodEntry.dayOf(DateTime.now().subtract(Duration(days: daysAgo)));
    return MoodEntry(
      id: '$userId-$daysAgo',
      userId: userId,
      mood: m,
      entryDate: day,
      createdAt: day,
      note: note,
    );
  }

  group('password handling', () {
    test('the same password hashes differently for different users', () {
      final String a = PasswordHasher.encode('password123');
      final String b = PasswordHasher.encode('password123');
      expect(a, isNot(b), reason: 'salts must differ');
    });

    test('verify accepts the right password and rejects a wrong one', () {
      final String stored = PasswordHasher.encode('password123');
      expect(PasswordHasher.verify('password123', stored), isTrue);
      expect(PasswordHasher.verify('password124', stored), isFalse);
      expect(PasswordHasher.verify('', stored), isFalse);
    });

    test('a malformed stored value fails closed', () {
      expect(PasswordHasher.verify('x', 'not-a-valid-hash'), isFalse);
      expect(PasswordHasher.verify('x', ''), isFalse);
    });

    test('the plaintext never appears in the stored value', () {
      final String stored = PasswordHasher.encode('hunter2password');
      expect(stored.contains('hunter2password'), isFalse);
    });
  });

  group('sign up and sign in', () {
    test('a new account can sign in', () async {
      await makeStudent('a@test.com');
      await auth.signOut();
      final AppUser user =
          await auth.signIn(email: 'a@test.com', password: 'password123');
      expect(user.email, 'a@test.com');
    });

    test('email is matched case-insensitively', () async {
      await makeStudent('Mixed@Test.com');
      await auth.signOut();
      final AppUser user =
          await auth.signIn(email: 'mixed@test.com', password: 'password123');
      expect(user.email, 'mixed@test.com');
    });

    test('a duplicate email is rejected', () async {
      await makeStudent('dup@test.com');
      expect(
        () => makeStudent('dup@test.com'),
        throwsA(isA<AppException>()),
      );
    });

    test('a wrong password is rejected', () async {
      await makeStudent('b@test.com');
      expect(
        () => auth.signIn(email: 'b@test.com', password: 'wrongpassword'),
        throwsA(isA<AppException>()),
      );
    });

    test('an unknown email is rejected the same way as a wrong password',
        () async {
      await makeStudent('c@test.com');
      try {
        await auth.signIn(email: 'nobody@test.com', password: 'password123');
        fail('should have thrown');
      } on AppException catch (e) {
        expect(e.code, 'invalid_credentials');
      }
    });
  });

  group('mood entries', () {
    test('an entry is saved and read back', () async {
      final AppUser u = await makeStudent('m1@test.com');
      await moods.upsert(entry(u.id, MoodType.calm, 0, note: 'ok day'));

      final List<MoodEntry> list = await moods.listForUser(u.id);
      expect(list, hasLength(1));
      expect(list.first.mood, MoodType.calm);
      expect(list.first.note, 'ok day');
    });

    test('a second entry for the same day replaces the first', () async {
      final AppUser u = await makeStudent('m2@test.com');
      await moods.upsert(entry(u.id, MoodType.sad, 0));
      await moods.upsert(MoodEntry(
        id: 'different-id',
        userId: u.id,
        mood: MoodType.happy,
        entryDate: MoodEntry.dayOf(DateTime.now()),
        createdAt: DateTime.now(),
      ));

      final List<MoodEntry> list = await moods.listForUser(u.id);
      expect(list, hasLength(1), reason: 'one entry per day');
      expect(list.first.mood, MoodType.happy);
    });

    test('entries come back newest first', () async {
      final AppUser u = await makeStudent('m3@test.com');
      await moods.upsert(entry(u.id, MoodType.sad, 3));
      await moods.upsert(entry(u.id, MoodType.calm, 0));
      await moods.upsert(entry(u.id, MoodType.tired, 1));

      final List<MoodEntry> list = await moods.listForUser(u.id);
      expect(list.map((MoodEntry e) => e.mood).toList(),
          <MoodType>[MoodType.calm, MoodType.tired, MoodType.sad]);
    });

    test('limitDays excludes older entries', () async {
      final AppUser u = await makeStudent('m4@test.com');
      await moods.upsert(entry(u.id, MoodType.calm, 0));
      await moods.upsert(entry(u.id, MoodType.sad, 20));

      final List<MoodEntry> week =
          await moods.listForUser(u.id, limitDays: 7);
      expect(week, hasLength(1));
    });

    test('one student never sees another student\'s entries', () async {
      final AppUser a = await makeStudent('x@test.com');
      final AppUser b = await makeStudent('y@test.com');
      await moods.upsert(entry(a.id, MoodType.sad, 0));

      expect(await moods.listForUser(b.id), isEmpty);
    });
  });

  group('counsellor access is consent-gated', () {
    test('without a share, a counsellor sees nothing', () async {
      final AppUser s = await makeStudent('s1@test.com');
      final AppUser c = await makeCounsellor('c1@test.com');
      await moods.upsert(entry(s.id, MoodType.sad, 0));

      final List<MoodEntry> seen = await moods.listSharedWithCounsellor(
        counsellorId: c.id,
        studentId: s.id,
      );
      expect(seen, isEmpty);
    });

    test('booking alone does not grant access', () async {
      final AppUser s = await makeStudent('s2@test.com');
      final AppUser c = await makeCounsellor('c2@test.com');
      await moods.upsert(entry(s.id, MoodType.sad, 0));

      await appts.book(Appointment(
        id: 'ap1',
        studentId: s.id,
        counsellorId: c.id,
        scheduledAt: DateTime.now().add(const Duration(days: 1)),
        status: AppointmentStatus.pending,
        createdAt: DateTime.now(),
      ));

      expect(
        await moods.listSharedWithCounsellor(
            counsellorId: c.id, studentId: s.id),
        isEmpty,
      );
    });

    test('an active share grants access', () async {
      final AppUser s = await makeStudent('s3@test.com');
      final AppUser c = await makeCounsellor('c3@test.com');
      await moods.upsert(entry(s.id, MoodType.sad, 0));
      await appts.setShare(
          studentId: s.id, counsellorId: c.id, active: true);

      final List<MoodEntry> seen = await moods.listSharedWithCounsellor(
          counsellorId: c.id, studentId: s.id);
      expect(seen, hasLength(1));
    });

    test('revoking a share removes access again', () async {
      final AppUser s = await makeStudent('s4@test.com');
      final AppUser c = await makeCounsellor('c4@test.com');
      await moods.upsert(entry(s.id, MoodType.sad, 0));

      await appts.setShare(studentId: s.id, counsellorId: c.id, active: true);
      expect(
        await moods.listSharedWithCounsellor(
            counsellorId: c.id, studentId: s.id),
        hasLength(1),
      );

      await appts.setShare(studentId: s.id, counsellorId: c.id, active: false);
      expect(
        await moods.listSharedWithCounsellor(
            counsellorId: c.id, studentId: s.id),
        isEmpty,
      );
    });

    test('a share with one counsellor does not leak to another', () async {
      final AppUser s = await makeStudent('s5@test.com');
      final AppUser c1 = await makeCounsellor('c5a@test.com');
      final AppUser c2 = await makeCounsellor('c5b@test.com');
      await moods.upsert(entry(s.id, MoodType.sad, 0));
      await appts.setShare(
          studentId: s.id, counsellorId: c1.id, active: true);

      expect(
        await moods.listSharedWithCounsellor(
            counsellorId: c1.id, studentId: s.id),
        hasLength(1),
      );
      expect(
        await moods.listSharedWithCounsellor(
            counsellorId: c2.id, studentId: s.id),
        isEmpty,
      );
    });

    test('studentsSharingWith lists only consenting students', () async {
      final AppUser sharing = await makeStudent('s6a@test.com');
      final AppUser notSharing = await makeStudent('s6b@test.com');
      final AppUser c = await makeCounsellor('c6@test.com');

      await appts.setShare(
          studentId: sharing.id, counsellorId: c.id, active: true);
      await appts.setShare(
          studentId: notSharing.id, counsellorId: c.id, active: false);

      final List<AppUser> list = await appts.studentsSharingWith(c.id);
      expect(list.map((AppUser u) => u.id).toList(), <String>[sharing.id]);
    });
  });

  group('appointments', () {
    test('a booked appointment appears for both sides', () async {
      final AppUser s = await makeStudent('ap-s@test.com');
      final AppUser c = await makeCounsellor('ap-c@test.com');

      await appts.book(Appointment(
        id: 'ap2',
        studentId: s.id,
        counsellorId: c.id,
        scheduledAt: DateTime.now().add(const Duration(days: 2)),
        status: AppointmentStatus.pending,
        createdAt: DateTime.now(),
      ));

      expect(await appts.forStudent(s.id), hasLength(1));
      expect(await appts.forCounsellor(c.id), hasLength(1));
    });

    test('status updates persist', () async {
      final AppUser s = await makeStudent('ap-s2@test.com');
      final AppUser c = await makeCounsellor('ap-c2@test.com');
      await appts.book(Appointment(
        id: 'ap3',
        studentId: s.id,
        counsellorId: c.id,
        scheduledAt: DateTime.now().add(const Duration(days: 2)),
        status: AppointmentStatus.pending,
        createdAt: DateTime.now(),
      ));

      final Appointment updated =
          await appts.updateStatus('ap3', AppointmentStatus.confirmed);
      expect(updated.status, AppointmentStatus.confirmed);

      final List<Appointment> list = await appts.forStudent(s.id);
      expect(list.first.status, AppointmentStatus.confirmed);
    });

    test('only active counsellors are offered for booking', () async {
      await makeCounsellor('active@test.com');
      final AppUser disabled = await makeCounsellor('disabled@test.com');
      await AdminRepositoryLocal(db).setActive(disabled.id, false);

      final List<AppUser> list = await appts.listCounsellors();
      expect(list.map((AppUser u) => u.email).toList(),
          <String>['active@test.com']);
    });
  });

  group('account deletion', () {
    test('deleting an account removes every record it owns', () async {
      final AppUser s = await makeStudent('del@test.com');
      final AppUser c = await makeCounsellor('del-c@test.com');

      await moods.upsert(entry(s.id, MoodType.sad, 0));
      await moods.upsert(entry(s.id, MoodType.calm, 1));
      await appts.book(Appointment(
        id: 'ap4',
        studentId: s.id,
        counsellorId: c.id,
        scheduledAt: DateTime.now().add(const Duration(days: 1)),
        status: AppointmentStatus.pending,
        createdAt: DateTime.now(),
      ));
      await appts.setShare(
          studentId: s.id, counsellorId: c.id, active: true);

      await auth.deleteAccount(s.id);

      expect(await moods.listForUser(s.id), isEmpty);
      expect(await appts.forCounsellor(c.id), isEmpty);
      expect(await appts.studentsSharingWith(c.id), isEmpty);
      expect(await appts.shareBetween(s.id, c.id), isNull);
    });

    test('deleting one account leaves another untouched', () async {
      final AppUser a = await makeStudent('keep-a@test.com');
      final AppUser b = await makeStudent('keep-b@test.com');
      await moods.upsert(entry(a.id, MoodType.sad, 0));
      await moods.upsert(entry(b.id, MoodType.happy, 0));

      await auth.deleteAccount(a.id);

      expect(await moods.listForUser(a.id), isEmpty);
      expect(await moods.listForUser(b.id), hasLength(1));
    });
  });

  group('disabled accounts', () {
    test('a disabled account cannot sign in', () async {
      final AppUser u = await makeStudent('dis@test.com');
      await AdminRepositoryLocal(db).setActive(u.id, false);
      await auth.signOut();

      expect(
        () => auth.signIn(email: 'dis@test.com', password: 'password123'),
        throwsA(isA<AppException>()),
      );
    });

    test('the admin list never carries password material', () async {
      await makeStudent('admin-view@test.com');
      final List<AppUser> list = await AdminRepositoryLocal(db).listUsers();
      expect(list, isNotEmpty);
      expect(list.first.toMap().containsKey('password_hash'), isFalse);
    });
  });
  group('journal', () {
    late JournalRepositoryLocal journal;

    setUp(() => journal = JournalRepositoryLocal(db));

    test('an entry is saved and read back newest first', () async {
      final AppUser user = await makeStudent('journal@example.edu');
      await journal.add(user.id, 'First one');
      await journal.add(user.id, 'Second one');

      final List<JournalEntry> list = await journal.listForUser(user.id);
      expect(list.length, 2);
      expect(list.first.text, 'Second one');
    });

    test('surrounding whitespace is trimmed before storing', () async {
      final AppUser user = await makeStudent('journal2@example.edu');
      await journal.add(user.id, '   padded   ');
      final List<JournalEntry> list = await journal.listForUser(user.id);
      expect(list.single.text, 'padded');
    });

    test('one student never sees another journal', () async {
      final AppUser a = await makeStudent('ja@example.edu');
      final AppUser b = await makeStudent('jb@example.edu');
      await journal.add(a.id, 'mine');

      expect(await journal.listForUser(b.id), isEmpty);
    });

    test('editing replaces the text, deleting removes the row', () async {
      final AppUser user = await makeStudent('journal3@example.edu');
      final JournalEntry entry = await journal.add(user.id, 'before');

      await journal.update(entry.id, 'after');
      expect((await journal.listForUser(user.id)).single.text, 'after');

      await journal.delete(entry.id);
      expect(await journal.listForUser(user.id), isEmpty);
    });

    test('deleting the account takes the journal with it', () async {
      final AppUser user = await makeStudent('journal4@example.edu');
      await journal.add(user.id, 'something');

      final Database raw = await db.database;
      await raw.delete('users', where: 'id = ?', whereArgs: <Object?>[user.id]);

      expect(await journal.listForUser(user.id), isEmpty);
    });

    test('a long entry previews its first line only', () {
      final JournalEntry entry = JournalEntry(
        id: 'x',
        userId: 'u',
        text: 'The headline line\nand a second line nobody should see',
        createdAt: DateTime(2026, 11, 12),
      );
      expect(entry.preview, 'The headline line');
    });
  });

  group('mind games', () {
    late MindGameRepositoryLocal games;

    setUp(() => games = MindGameRepositoryLocal(db));

    MindGameSession run(
      String userId, {
      required String id,
      MindGameKind kind = MindGameKind.stroop,
      int daysAgo = 0,
      int score = 10,
      int total = 12,
      int seconds = 45,
    }) =>
        MindGameSession(
          id: id,
          userId: userId,
          kind: kind,
          startedAt: DateTime.now().subtract(Duration(days: daysAgo)),
          durationSeconds: seconds,
          score: score,
          total: total,
        );

    test('a finished run is saved and read back newest first', () async {
      final AppUser user = await makeStudent('game@example.edu');
      await games.saveSession(run(user.id, id: 'g1', daysAgo: 2));
      await games.saveSession(run(user.id, id: 'g2'));

      final List<MindGameSession> list = await games.sessionsForUser(user.id);
      expect(list.length, 2);
      expect(list.first.id, 'g2');
    });

    test('the kind, score and duration survive the round trip', () async {
      final AppUser user = await makeStudent('game2@example.edu');
      await games.saveSession(run(
        user.id,
        id: 'g3',
        kind: MindGameKind.sequence,
        score: 8,
        total: 8,
        seconds: 96,
      ));

      final MindGameSession saved =
          (await games.sessionsForUser(user.id)).single;
      expect(saved.kind, MindGameKind.sequence);
      expect(saved.score, 8);
      expect(saved.total, 8);
      expect(saved.durationSeconds, 96);
      expect(saved.isPerfect, isTrue);
    });

    test('one student never sees another run', () async {
      final AppUser a = await makeStudent('ga@example.edu');
      final AppUser b = await makeStudent('gb@example.edu');
      await games.saveSession(run(a.id, id: 'g4'));

      expect(await games.sessionsForUser(b.id), isEmpty);
    });

    test('deleting the account takes the runs with it', () async {
      final AppUser user = await makeStudent('game3@example.edu');
      await games.saveSession(run(user.id, id: 'g5'));

      await auth.deleteAccount(user.id);

      expect(await games.sessionsForUser(user.id), isEmpty);
    });
  });

  group('demonstration accounts', () {
    late AppDatabase seeded;
    late AuthRepositoryLocal seededAuth;

    setUp(() async {
      seeded = AppDatabase.instance;
      await seeded.close();
      await seeded.openInMemory();
      seededAuth = AuthRepositoryLocal(seeded);
    });

    test('every enabled role has an account that can sign in', () async {
      for (final (String name, String email, String role)
          in AppDatabase.enabledDemoAccounts) {
        final AppUser user = await seededAuth.signIn(
          email: email,
          password: AppConfig.demoPassword,
        );
        expect(user.name, name);
        expect(user.role.name, role);
        expect(user.isActive, isTrue);
      }
    });

    test('a switched-off role gets no account', () async {
      for (final (String, String, String) account in AppDatabase.demoAccounts) {
        if (AppDatabase.enabledDemoAccounts.contains(account)) continue;
        await expectLater(
          seededAuth.signIn(
              email: account.$2, password: AppConfig.demoPassword),
          throwsA(isA<AppException>()),
          reason: '${account.$3} can still sign in',
        );
      }
    });

    test('the seeded password is not stored in plain text', () async {
      final Database raw = await seeded.database;
      final List<Map<String, Object?>> rows = await raw.query(
        'users',
        where: 'email = ?',
        whereArgs: <Object?>['student@demo.local'],
      );
      final String stored = rows.single['password_hash']! as String;
      expect(stored, isNot(contains(AppConfig.demoPassword)));
      expect(stored, contains(r'$'));
    });

    test('a wrong password is still rejected on a seeded account', () async {
      await expectLater(
        seededAuth.signIn(
            email: 'student@demo.local', password: 'not-the-password'),
        throwsA(isA<AppException>()),
      );
    });

    test('the seeded addresses are distinct', () {
      final Set<String> emails = AppDatabase.demoAccounts
          .map(((String, String, String) r) => r.$2)
          .toSet();
      expect(emails.length, AppDatabase.demoAccounts.length);
    });

    Future<String> seededStudentId() async {
      final Database raw = await seeded.database;
      final List<Map<String, Object?>> rows = await raw.query(
        'users',
        columns: <String>['id'],
        where: 'email = ?',
        whereArgs: <Object?>['student@demo.local'],
      );
      return rows.single['id']! as String;
    }

    test('the seeded student has a week of moods behind them', () async {
      final Database raw = await seeded.database;
      final List<Map<String, Object?>> rows = await raw.query(
        'mood_entries',
        where: 'user_id = ?',
        whereArgs: <Object?>[await seededStudentId()],
      );
      expect(rows.length, 7);
      expect(
        rows
            .map((Map<String, Object?> r) => r['entry_date']! as String)
            .toSet()
            .length,
        7,
      );
    });

    test('no seeded history belongs to anyone but the student', () async {
      final Database raw = await seeded.database;
      final String studentId = await seededStudentId();
      for (final String table in <String>[
        'mood_entries',
        'assessment_attempts',
        'relaxation_sessions',
        'deadlines',
        'focus_sessions',
        'habit_ticks',
      ]) {
        final List<Map<String, Object?>> strays = await raw.query(
          table,
          where: 'user_id != ?',
          whereArgs: <Object?>[studentId],
        );
        expect(strays, isEmpty, reason: '$table holds a row for someone else');
      }
    });

    test('every seeded attempt totals what its answers add up to', () async {
      final Database raw = await seeded.database;
      final List<Map<String, Object?>> attempts =
          await raw.query('assessment_attempts');
      expect(attempts, isNotEmpty);

      for (final Map<String, Object?> attempt in attempts) {
        final List<Map<String, Object?>> answers = await raw.query(
          'assessment_answers',
          where: 'attempt_id = ?',
          whereArgs: <Object?>[attempt['id']],
        );
        final int summed = answers.fold(
          0,
          (int sum, Map<String, Object?> a) => sum + (a['value']! as int),
        );
        expect(summed, attempt['total_score'],
            reason: 'a score the app could not have produced');
        expect(attempt['total_score'] as int,
            lessThanOrEqualTo(attempt['max_score']! as int));
      }
    });

    test('the seeded deadlines have not already passed', () async {
      final Database raw = await seeded.database;
      final List<Map<String, Object?>> rows = await raw.query('deadlines');
      expect(rows, isNotEmpty);
      for (final Map<String, Object?> row in rows) {
        expect(
          DateTime.parse(row['due_at']! as String).isAfter(DateTime.now()),
          isTrue,
          reason: '${row['title']} is already overdue',
        );
      }
    });

    test('sharing is seeded only when counselling is on', () async {
      final Database raw = await seeded.database;
      final List<Map<String, Object?>> shares = await raw.query('mood_shares');
      if (!Features.counselling) {
        expect(shares, isEmpty);
        return;
      }
      expect(shares.length, 1);
      expect(shares.single['student_id'], await seededStudentId());
      expect(shares.single['active'], 1);

      final List<Map<String, Object?>> counsellor = await raw.query(
        'users',
        columns: <String>['id'],
        where: 'email = ?',
        whereArgs: <Object?>['counsellor@demo.local'],
      );
      expect(shares.single['counsellor_id'], counsellor.single['id']);
    });
  });

}
