import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindcare/data/local/app_database.dart';
import 'package:mindcare/data/local/auth_repository_local.dart';
import 'package:mindcare/data/local/student_life_repository_local.dart';
import 'package:mindcare/domain/entities/app_user.dart';
import 'package:mindcare/domain/entities/assessment.dart';
import 'package:mindcare/domain/entities/mood_entry.dart';
import 'package:mindcare/domain/entities/relaxation.dart';
import 'package:mindcare/domain/entities/student_life.dart';
import 'package:mindcare/domain/services/recommendation_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Uuid uuid = Uuid();
  final DateTime now = DateTime(2026, 11, 10, 14);

  group('Deadline.daysLeft', () {
    Deadline at(DateTime due) => Deadline(
          id: 'd',
          userId: 'u',
          title: 't',
          kind: DeadlineKind.exam,
          dueAt: due,
          createdAt: now,
        );

    test('counts whole days, ignoring the clock', () {
      expect(
        at(DateTime(2026, 11, 11, 8)).daysLeft(DateTime(2026, 11, 10, 23)),
        1,
      );
    });

    test('today is zero whatever the hour', () {
      expect(at(DateTime(2026, 11, 10, 8)).daysLeft(now), 0);
      expect(at(DateTime(2026, 11, 10, 23)).daysLeft(now), 0);
    });

    test('a past date is negative', () {
      expect(at(DateTime(2026, 11, 8)).daysLeft(now), -2);
    });

    test('isSoon covers today through a week out, and nothing outside', () {
      expect(at(now).isSoonAt(now), isTrue, reason: 'today');
      expect(at(now.add(const Duration(days: 7))).isSoonAt(now), isTrue,
          reason: 'seven days out');
      expect(at(now.add(const Duration(days: 8))).isSoonAt(now), isFalse,
          reason: 'eight days is outside the window');
      expect(at(now.subtract(const Duration(days: 1))).isSoonAt(now), isFalse,
          reason: 'yesterday is not soon');
    });

    test('isPastAt and isTodayAt agree with daysLeft', () {
      expect(at(now).isTodayAt(now), isTrue);
      expect(at(now).isPastAt(now), isFalse);
      expect(at(now.subtract(const Duration(days: 1))).isPastAt(now), isTrue);
    });

    test('the no-argument getters read the real clock', () {
      final DateTime realNow = DateTime.now();
      final Deadline tomorrow =
          at(realNow.add(const Duration(days: 1)));
      expect(tomorrow.isPast, isFalse);
      expect(tomorrow.isSoon, isTrue);
      expect(tomorrow.isToday, isFalse);
    });
  });

  group('student-life recommendation rules', () {
    const RecommendationEngine engine = RecommendationEngine();

    Deadline deadline(DeadlineKind kind, int inDays, {String title = 'Exam'}) =>
        Deadline(
          id: 'd$inDays',
          userId: 'u',
          title: title,
          kind: kind,
          dueAt: now.add(Duration(days: inDays)),
          createdAt: now,
        );

    FocusSession focus({
      required int minutes,
      int daysAgo = 0,
      bool completed = true,
    }) =>
        FocusSession(
          id: 'f$minutes$daysAgo',
          userId: 'u',
          startedAt: now.subtract(Duration(days: daysAgo)),
          plannedMinutes: minutes,
          focusedSeconds: minutes * 60,
          completed: completed,
        );

    RecommendationInput input({
      List<Deadline> deadlines = const <Deadline>[],
      List<FocusSession> focusSessions = const <FocusSession>[],
      List<MoodEntry> moods = const <MoodEntry>[],
    }) =>
        RecommendationInput(
          recentMoods: moods,
          lastAttempt: null,
          recentSessions: const <RelaxationSession>[],
          deadlines: deadlines,
          focusSessions: focusSessions,
          now: now,
        );

    Set<String> codes(RecommendationInput i) =>
        engine.evaluate(i).map((Recommendation r) => r.ruleCode).toSet();

    test('an exam within three days fires R8', () {
      final Set<String> out =
          codes(input(deadlines: <Deadline>[deadline(DeadlineKind.exam, 2)]));
      expect(out.any((String c) => c.startsWith('R8_EXAM_IN_')), isTrue);
    });

    test('an exam further out does not fire R8', () {
      final Set<String> out =
          codes(input(deadlines: <Deadline>[deadline(DeadlineKind.exam, 10)]));
      expect(out.any((String c) => c.startsWith('R8_')), isFalse);
    });

    test('a completed deadline is ignored', () {
      final Deadline done =
          deadline(DeadlineKind.exam, 1).copyWith(done: true);
      expect(codes(input(deadlines: <Deadline>[done]))
          .any((String c) => c.startsWith('R8_')), isFalse);
    });

    test('a past deadline is ignored', () {
      final Set<String> out =
          codes(input(deadlines: <Deadline>[deadline(DeadlineKind.exam, -3)]));
      expect(out.any((String c) => c.startsWith('R8_')), isFalse);
    });

    test('a non-exam deadline within two days fires R9, not R8', () {
      final Set<String> out = codes(input(
          deadlines: <Deadline>[deadline(DeadlineKind.assignment, 1)]));
      expect(out, contains('R9_DEADLINE_CLOSE'));
      expect(out.any((String c) => c.startsWith('R8_')), isFalse);
    });

    test('R10 fires when deadlines exist and nothing was focused today', () {
      expect(
        codes(input(deadlines: <Deadline>[deadline(DeadlineKind.exam, 20)])),
        contains('R10_NO_FOCUS_TODAY'),
      );
    });

    test('a completed session today silences R10', () {
      final Set<String> out = codes(input(
        deadlines: <Deadline>[deadline(DeadlineKind.exam, 20)],
        focusSessions: <FocusSession>[focus(minutes: 25)],
      ));
      expect(out, isNot(contains('R10_NO_FOCUS_TODAY')));
    });

    test('an abandoned session does not silence R10', () {
      final Set<String> out = codes(input(
        deadlines: <Deadline>[deadline(DeadlineKind.exam, 20)],
        focusSessions: <FocusSession>[
          focus(minutes: 25, completed: false)
        ],
      ));
      expect(out, contains('R10_NO_FOCUS_TODAY'));
    });

    test('R11 fires only when nothing is planned', () {
      expect(codes(input()), contains('R11_NO_DEADLINES'));
      expect(
        codes(input(deadlines: <Deadline>[deadline(DeadlineKind.exam, 30)])),
        isNot(contains('R11_NO_DEADLINES')),
      );
    });

    test('two hours of focus today suggests a break', () {
      final Set<String> out = codes(input(focusSessions: <FocusSession>[
        focus(minutes: 60),
        focus(minutes: 60, daysAgo: 0),
      ]));
      expect(out, contains('R12_LONG_STUDY_DAY'));
    });

    test('yesterday\'s focus does not count toward today\'s total', () {
      final Set<String> out = codes(input(focusSessions: <FocusSession>[
        focus(minutes: 120, daysAgo: 1),
      ]));
      expect(out, isNot(contains('R12_LONG_STUDY_DAY')));
    });

    test('an imminent exam outranks everything else', () {
      final List<Recommendation> out = engine.evaluate(input(
        deadlines: <Deadline>[deadline(DeadlineKind.exam, 1)],
        moods: const <MoodEntry>[],
      ));
      expect(out.first.ruleCode, startsWith('R8_EXAM_IN_'));
    });

    test('the soonest open deadline is the one used', () {
      final List<Recommendation> out = engine.evaluate(input(deadlines: <Deadline>[
        deadline(DeadlineKind.exam, 9, title: 'Later'),
        deadline(DeadlineKind.exam, 1, title: 'Sooner'),
      ]));
      final Recommendation r = out.firstWhere(
          (Recommendation x) => x.ruleCode.startsWith('R8_'));
      expect(r.reason(false), contains('Sooner'));
    });
  });

  group('student-life repository', () {
    late AppDatabase db;
    late StudentLifeRepositoryLocal repo;
    late AppUser user;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      db = AppDatabase.instance;
      await db.openInMemory();
      await db.clearAll();
      repo = StudentLifeRepositoryLocal(db);
      user = await AuthRepositoryLocal(db).signUp(
        name: 'S',
        email: 'sl@test.com',
        password: 'password123',
        role: UserRole.student,
      );
    });

    tearDown(() async => db.close());

    Deadline make(String title, int inDays) => Deadline(
          id: uuid.v4(),
          userId: user.id,
          title: title,
          kind: DeadlineKind.assignment,
          dueAt: DateTime.now().add(Duration(days: inDays)),
          createdAt: DateTime.now(),
        );

    test('deadlines come back soonest first', () async {
      await repo.saveDeadline(make('later', 10));
      await repo.saveDeadline(make('sooner', 2));

      final List<Deadline> list = await repo.deadlines(user.id);
      expect(list.map((Deadline d) => d.title).toList(),
          <String>['sooner', 'later']);
    });

    test('completed deadlines are hidden unless asked for', () async {
      final Deadline d = make('done one', 3);
      await repo.saveDeadline(d);
      await repo.setDeadlineDone(d.id, true);

      expect(await repo.deadlines(user.id), isEmpty);
      expect(await repo.deadlines(user.id, includeDone: true), hasLength(1));
    });

    test('a focus session is stored and read back', () async {
      await repo.saveFocusSession(FocusSession(
        id: uuid.v4(),
        userId: user.id,
        startedAt: DateTime.now(),
        plannedMinutes: 25,
        focusedSeconds: 1500,
        completed: true,
        label: 'Chapter 4',
      ));

      final List<FocusSession> list = await repo.focusSessions(user.id);
      expect(list, hasLength(1));
      expect(list.first.focusedMinutes, 25);
      expect(list.first.label, 'Chapter 4');
    });

    test('toggling a habit adds then removes it', () async {
      final DateTime today = DateTime.now();

      await repo.toggleHabit(user.id, DailyHabit.moved, today);
      expect(await repo.habitsForDay(user.id, today),
          contains(DailyHabit.moved));

      await repo.toggleHabit(user.id, DailyHabit.moved, today);
      expect(await repo.habitsForDay(user.id, today), isEmpty);
    });

    test('a habit is independent per day', () async {
      final DateTime today = DateTime.now();
      final DateTime yesterday = today.subtract(const Duration(days: 1));

      await repo.toggleHabit(user.id, DailyHabit.moved, today);
      expect(await repo.habitsForDay(user.id, yesterday), isEmpty);
    });

    test('habits of different kinds coexist on one day', () async {
      final DateTime today = DateTime.now();
      await repo.toggleHabit(user.id, DailyHabit.moved, today);
      await repo.toggleHabit(user.id, DailyHabit.sleptEnough, today);

      expect(await repo.habitsForDay(user.id, today), hasLength(2));
    });

    test('deleting the account removes deadlines, focus and habits',
        () async {
      await repo.saveDeadline(make('gone', 5));
      await repo.saveFocusSession(FocusSession(
        id: uuid.v4(),
        userId: user.id,
        startedAt: DateTime.now(),
        plannedMinutes: 25,
        focusedSeconds: 600,
        completed: true,
      ));
      await repo.toggleHabit(user.id, DailyHabit.moved, DateTime.now());

      await AuthRepositoryLocal(db).deleteAccount(user.id);

      expect(await repo.deadlines(user.id, includeDone: true), isEmpty);
      expect(await repo.focusSessions(user.id), isEmpty);
      expect(await repo.habitsForDay(user.id, DateTime.now()), isEmpty);
    });

    test('one student never sees another\'s deadlines', () async {
      final AppUser other = await AuthRepositoryLocal(db).signUp(
        name: 'O',
        email: 'other@test.com',
        password: 'password123',
        role: UserRole.student,
      );
      await repo.saveDeadline(make('mine', 4));

      expect(await repo.deadlines(other.id), isEmpty);
    });
  });

  group('assessment entity sanity', () {
    test('ScoreBand values are all distinct names', () {
      expect(ScoreBand.values.map((ScoreBand b) => b.name).toSet().length,
          ScoreBand.values.length);
    });
  });
  group('the domain layer never reads the device clock', () {
    test('no file under lib/domain uses isPast or isSoon without a clock',
        () {
      final List<String> offenders = <String>[];
      for (final FileSystemEntity f
          in Directory('lib/domain').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path.endsWith('student_life.dart')) continue;

        final List<String> lines = f.readAsLinesSync();
        for (int i = 0; i < lines.length; i++) {
          if (RegExp(r'\.(isPast|isSoon)(?!At)').hasMatch(lines[i])) {
            offenders.add('${f.path}:${i + 1}');
          }
        }
      }
      expect(offenders, isEmpty,
          reason: 'these read the device clock inside logic that is given '
              'one: $offenders');
    });

    test('the check can fail', () {
      expect(RegExp(r'\.(isPast|isSoon)(?!At)').hasMatch('if (d.isPast)'),
          isTrue);
      expect(
          RegExp(r'\.(isPast|isSoon)(?!At)')
              .hasMatch('if (d.isPastAt(now))'),
          isFalse);
    });
  });

}
