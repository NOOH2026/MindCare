import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/features.dart';
import '../domain/entities/app_user.dart';
import '../domain/entities/assessment.dart';
import '../domain/entities/journal_entry.dart';
import '../domain/entities/mind_game.dart';
import '../domain/entities/mood_entry.dart';
import '../domain/entities/relaxation.dart';
import '../domain/entities/student_life.dart';
import '../domain/repositories/repositories.dart';
import '../domain/services/chat_engine.dart';
import '../domain/services/recommendation_engine.dart';
import '../domain/services/safety_service.dart';
import '../domain/services/scoring_service.dart';
import 'firebase/appointment_repository_firebase.dart';
import 'firebase/auth_repository_firebase.dart';
import 'firebase/content_repositories_firebase.dart';
import 'firebase/journal_repository_firebase.dart';
import 'firebase/mood_repository_firebase.dart';
import 'firebase/student_life_repository_firebase.dart';
import 'local/app_database.dart';
import 'local/content_repositories_local.dart';
import 'local/student_life_repository_local.dart' show StudentLifeRepository;

final Provider<AppDatabase> databaseProvider =
    Provider<AppDatabase>((Ref ref) => AppDatabase.instance);

final Provider<SharedPreferences> sharedPrefsProvider =
    Provider<SharedPreferences>(
  (Ref ref) => throw UnimplementedError('sharedPrefsProvider not initialised'),
);

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((Ref ref) => AuthRepositoryFirebase());

final Provider<MoodRepository> moodRepositoryProvider =
    Provider<MoodRepository>((Ref ref) => const MoodRepositoryFirebase());

final Provider<JournalRepository> journalRepositoryProvider =
    Provider<JournalRepository>(
        (Ref ref) => const JournalRepositoryFirebase());

final Provider<AssessmentRepository> assessmentRepositoryProvider =
    Provider<AssessmentRepository>(
        (Ref ref) => const AssessmentRepositoryFirebase());

final Provider<ChatRepository> chatRepositoryProvider =
    Provider<ChatRepository>((Ref ref) => const ChatRepositoryFirebase());

final Provider<RelaxationRepository> relaxationRepositoryProvider =
    Provider<RelaxationRepository>(
        (Ref ref) => const RelaxationRepositoryFirebase());

final Provider<MindGameRepository> mindGameRepositoryProvider =
    Provider<MindGameRepository>(
        (Ref ref) => const MindGameRepositoryFirebase());

final Provider<LibraryRepository> libraryRepositoryProvider =
    Provider<LibraryRepository>((Ref ref) => const LibraryRepositoryLocal());

final Provider<AppointmentRepository> appointmentRepositoryProvider =
    Provider<AppointmentRepository>(
        (Ref ref) => const AppointmentRepositoryFirebase());

final Provider<StudentLifeRepository> studentLifeRepositoryProvider =
    Provider<StudentLifeRepository>(
        (Ref ref) => const StudentLifeRepositoryFirebase());

final Provider<AdminRepository> adminRepositoryProvider =
    Provider<AdminRepository>((Ref ref) => const AdminRepositoryFirebase());

final Provider<SafetyService> safetyServiceProvider =
    Provider<SafetyService>((Ref ref) => const SafetyService());

final Provider<ScoringService> scoringServiceProvider =
    Provider<ScoringService>((Ref ref) => const ScoringService());

final Provider<ChatEngine> chatEngineProvider = Provider<ChatEngine>(
    (Ref ref) => ChatEngine(safety: ref.watch(safetyServiceProvider)));

final Provider<RecommendationEngine> recommendationEngineProvider =
    Provider<RecommendationEngine>((Ref ref) => const RecommendationEngine());

class SessionNotifier extends StateNotifier<AsyncValue<AppUser?>> {
  SessionNotifier(this._auth) : super(const AsyncValue<AppUser?>.loading()) {
    restore();
  }

  final AuthRepository _auth;

  Future<void> restore() async {
    state = const AsyncValue<AppUser?>.loading();
    try {
      state = AsyncValue<AppUser?>.data(await _auth.currentUser());
    } catch (e, st) {
      state = AsyncValue<AppUser?>.error(e, st);
    }
  }

  Future<AppUser> signIn(String email, String password) async {
    final AppUser user = await _auth.signIn(email: email, password: password);
    state = AsyncValue<AppUser?>.data(user);
    return user;
  }

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final AppUser user = await _auth.signUp(
      name: name,
      email: email,
      password: password,
      role: role,
    );
    state = AsyncValue<AppUser?>.data(user);
    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = const AsyncValue<AppUser?>.data(null);
  }

  Future<void> deleteAccount() async {
    final AppUser? user = state.value;
    if (user == null) return;
    await _auth.deleteAccount(user.id);
    state = const AsyncValue<AppUser?>.data(null);
  }
}

final StateNotifierProvider<SessionNotifier, AsyncValue<AppUser?>>
    sessionProvider =
    StateNotifierProvider<SessionNotifier, AsyncValue<AppUser?>>(
  (Ref ref) => SessionNotifier(ref.watch(authRepositoryProvider)),
);

final Provider<AppUser?> currentUserProvider =
    Provider<AppUser?>((Ref ref) => ref.watch(sessionProvider).value);

class SettingsState {
  const SettingsState({required this.themeMode, required this.locale});

  final ThemeMode themeMode;

  final Locale? locale;

  SettingsState copyWith({ThemeMode? themeMode, Locale? locale, bool clearLocale = false}) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        locale: clearLocale ? null : (locale ?? this.locale),
      );
}

final StateNotifierProvider<OnboardingNotifier, bool> onboardingSeenProvider =
    StateNotifierProvider<OnboardingNotifier, bool>(
  (Ref ref) => OnboardingNotifier(ref.watch(sharedPrefsProvider)),
);

class OnboardingNotifier extends StateNotifier<bool> {
  OnboardingNotifier(this._prefs)
      : super(_prefs.getBool(_key) ?? false);

  final SharedPreferences _prefs;
  static const String _key = 'mindcare.onboarding.seen';

  Future<void> markSeen() async {
    await _prefs.setBool(_key, true);
    state = true;
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier(this._prefs)
      : super(SettingsState(
          themeMode: _readTheme(_prefs),
          locale: _readLocale(_prefs),
        ));

  final SharedPreferences _prefs;

  static const String _themeKey = 'mindcare.settings.theme';
  static const String _localeKey = 'mindcare.settings.locale';

  static ThemeMode _readTheme(SharedPreferences p) {
    switch (p.getString(_themeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static Locale? _readLocale(SharedPreferences p) {
    final String? code = p.getString(_localeKey);
    return code == null ? null : Locale(code);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLocale(Locale? locale) async {
    state = state.copyWith(locale: locale, clearLocale: locale == null);
    if (locale == null) {
      await _prefs.remove(_localeKey);
    } else {
      await _prefs.setString(_localeKey, locale.languageCode);
    }
  }
}

final StateNotifierProvider<SettingsNotifier, SettingsState> settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>(
  (Ref ref) => SettingsNotifier(ref.watch(sharedPrefsProvider)),
);

final StateProvider<int> dataRevisionProvider = StateProvider<int>((Ref ref) => 0);

final FutureProvider<List<MoodEntry>> moodEntriesProvider =
    FutureProvider<List<MoodEntry>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <MoodEntry>[];
  return ref.watch(moodRepositoryProvider).listForUser(user.id);
});

final FutureProvider<List<JournalEntry>> journalProvider =
    FutureProvider<List<JournalEntry>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <JournalEntry>[];
  return ref.watch(journalRepositoryProvider).listForUser(user.id);
});

final FutureProvider<MoodEntry?> todayMoodProvider =
    FutureProvider<MoodEntry?>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(moodRepositoryProvider).entryForDay(user.id, DateTime.now());
});

final FutureProvider<List<Assessment>> assessmentsProvider =
    FutureProvider<List<Assessment>>(
  (Ref ref) => ref.watch(assessmentRepositoryProvider).listAssessments(),
);

final FutureProvider<List<AssessmentAttempt>> attemptsProvider =
    FutureProvider<List<AssessmentAttempt>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <AssessmentAttempt>[];
  return ref.watch(assessmentRepositoryProvider).attemptsForUser(user.id);
});

final FutureProvider<List<RelaxationSession>> sessionsProvider =
    FutureProvider<List<RelaxationSession>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <RelaxationSession>[];
  return ref.watch(relaxationRepositoryProvider).sessionsForUser(user.id);
});

final FutureProvider<List<MindGameSession>> gameSessionsProvider =
    FutureProvider<List<MindGameSession>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <MindGameSession>[];
  return ref.watch(mindGameRepositoryProvider).sessionsForUser(user.id);
});

final FutureProvider<List<Deadline>> deadlinesProvider =
    FutureProvider<List<Deadline>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <Deadline>[];
  return ref.watch(studentLifeRepositoryProvider).deadlines(user.id);
});

final FutureProvider<List<FocusSession>> focusSessionsProvider =
    FutureProvider<List<FocusSession>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <FocusSession>[];
  return ref
      .watch(studentLifeRepositoryProvider)
      .focusSessions(user.id, lastDays: 7);
});

final FutureProvider<Set<DailyHabit>> todayHabitsProvider =
    FutureProvider<Set<DailyHabit>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return <DailyHabit>{};
  return ref
      .watch(studentLifeRepositoryProvider)
      .habitsForDay(user.id, DateTime.now());
});

final FutureProvider<int> habitStreakProvider =
    FutureProvider<int>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return 0;

  final List<DateTime> days =
      await ref.watch(studentLifeRepositoryProvider).habitDays(user.id);
  if (days.isEmpty) return 0;

  final DateTime today = MoodEntry.dayOf(DateTime.now());
  final DateTime first = MoodEntry.dayOf(days.first);
  if (today.difference(first).inDays > 1) return 0;

  int streak = 0;
  DateTime cursor = first;
  for (final DateTime raw in days) {
    final DateTime d = MoodEntry.dayOf(raw);
    if (d == cursor) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    } else if (d.isBefore(cursor)) {
      break;
    }
  }
  return streak;
});

final FutureProvider<List<Recommendation>> recommendationsProvider =
    FutureProvider<List<Recommendation>>((Ref ref) async {
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <Recommendation>[];

  final List<MoodEntry> moods = await ref.watch(moodEntriesProvider.future);
  final List<AssessmentAttempt> attempts =
      await ref.watch(attemptsProvider.future);
  final List<RelaxationSession> sessions =
      await ref.watch(sessionsProvider.future);
  final List<Deadline> deadlines = await ref.watch(deadlinesProvider.future);
  final List<FocusSession> focus =
      await ref.watch(focusSessionsProvider.future);

  return ref
      .watch(recommendationEngineProvider)
      .evaluate(
        RecommendationInput(
          recentMoods: moods,
          lastAttempt: attempts.isEmpty ? null : attempts.first,
          recentSessions: sessions,
          deadlines: deadlines,
          focusSessions: focus,
          now: DateTime.now(),
        ),
      )
      .where((Recommendation r) => Features.allows(r.kind))
      .toList();
});
