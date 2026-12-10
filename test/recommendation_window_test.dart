import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/data/local/app_database.dart';
import 'package:mindcare/data/local/auth_repository_local.dart';
import 'package:mindcare/data/local/student_life_repository_local.dart';
import 'package:mindcare/domain/entities/app_user.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/domain/entities/relaxation.dart';
import 'package:mindcare/domain/entities/student_life.dart';
import 'package:mindcare/domain/services/recommendation_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const RecommendationEngine engine = RecommendationEngine();
  final DateTime now = DateTime(2026, 11, 10, 14);

  MoodEntry mood(MoodType type, int daysAgo) {
    final DateTime day = MoodEntry.dayOf(now.subtract(Duration(days: daysAgo)));
    return MoodEntry(
        id: 'm$daysAgo', userId: 'u1', mood: type, entryDate: day,
        createdAt: day);
  }

  RecommendationInput input(List<MoodEntry> moods) => RecommendationInput(
        recentMoods: moods,
        lastAttempt: null,
        recentSessions: const <RelaxationSession>[],
        now: now,
      );

  Set<String> codes(RecommendationInput i) =>
      engine.evaluate(i).map((Recommendation r) => r.ruleCode).toSet();

  group('a low run is found wherever it sits in the window', () {
    test('three low days from a MONTH ago still fire R3', () {
      final Set<String> out = codes(input(<MoodEntry>[
        mood(MoodType.sad, 30),
        mood(MoodType.sad, 31),
        mood(MoodType.anxious, 32),
      ]));
      expect(out, contains('R3_LOW_RUN_3_DAYS'),
          reason: 'DEFECT: stale run treated as current');
    });

    test('a good run since the bad patch does NOT clear it', () {
      final Set<String> out = codes(input(<MoodEntry>[
        mood(MoodType.happy, 0),
        mood(MoodType.happy, 1),
        mood(MoodType.sad, 30),
        mood(MoodType.sad, 31),
        mood(MoodType.sad, 32),
      ]));
      expect(out, isNot(contains('R3_LOW_RUN_3_DAYS')));
    });

    test('a gap before the run does not stop it counting', () {
      final Set<String> out = codes(input(<MoodEntry>[
        mood(MoodType.sad, 10),
        mood(MoodType.sad, 11),
        mood(MoodType.sad, 12),
      ]));
      expect(out, contains('R3_LOW_RUN_3_DAYS'),
          reason: 'DEFECT: run ended 10 days ago, reported as current');
    });
  });

  group('focus sessions and habit days count their windows differently', () {
    late AppDatabase db;
    late StudentLifeRepositoryLocal repo;
    late AppUser user;
    const Uuid uuid = Uuid();

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      db = AppDatabase.instance;
      await db.openInMemory();
      await db.clearAll();
      repo = StudentLifeRepositoryLocal(db);
      user = await AuthRepositoryLocal(db).signUp(
          name: 'S', email: 'probe@test.com', password: 'password123',
          role: UserRole.student);
    });
    tearDown(() async => db.close());

    Future<void> save(DateTime startedAt) => repo.saveFocusSession(FocusSession(
          id: uuid.v4(),
          userId: user.id,
          startedAt: startedAt,
          plannedMinutes: 25,
          focusedSeconds: 1500,
          completed: true,
        ));

    test('a session earlier today on day -6 drops out as the day goes on',
        () async {
      final DateTime nowReal = DateTime.now();
      await save(nowReal.subtract(const Duration(days: 6, hours: 20)));

      final List<FocusSession> week =
          await repo.focusSessions(user.id, lastDays: 7);
      await db.clearAll();
      user = await AuthRepositoryLocal(db).signUp(
          name: 'S2', email: 'probe2@test.com', password: 'password123',
          role: UserRole.student);
      await save(nowReal.subtract(const Duration(days: 7, hours: 1)));
      final List<FocusSession> week2 =
          await repo.focusSessions(user.id, lastDays: 7);

      expect(week, hasLength(1));
      expect(week2, isEmpty,
          reason: 'a session from calendar day -7 is dropped, while '
              'listForUser(limitDays: 7) would keep day -6..0 by date key');
    });

    test('habitDays uses lastDays-1 but focusSessions uses lastDays',
        () async {
      final DateTime nowReal = DateTime.now();
      await repo.toggleHabit(
          user.id, DailyHabit.moved, nowReal.subtract(const Duration(days: 6)));
      await save(nowReal.subtract(const Duration(days: 6)));

      final List<DateTime> hd = await repo.habitDays(user.id, lastDays: 7);
      final List<FocusSession> fs =
          await repo.focusSessions(user.id, lastDays: 7);
      expect(hd, hasLength(1), reason: 'day -6 inside 7-day key window');
      expect(fs, hasLength(1), reason: 'day -6 inside 168h window too');

      await repo.toggleHabit(
          user.id, DailyHabit.moved, nowReal.subtract(const Duration(days: 7)));
      await save(nowReal.subtract(const Duration(days: 7, minutes: 1)));
      final List<DateTime> hd2 = await repo.habitDays(user.id, lastDays: 8);
      final List<FocusSession> fs2 =
          await repo.focusSessions(user.id, lastDays: 7);
      expect(hd2.length, 2, reason: 'habitDays(8) keeps day -7');
      expect(fs2.length, 1,
          reason: 'DEFECT: focusSessions(7) silently drops the day -7 row');
    });
  });
}
