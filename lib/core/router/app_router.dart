import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../config/features.dart';
import '../../features/admin/admin_users_screen.dart';
import '../../features/appointments/appointments_screen.dart';
import '../../features/appointments/book_appointment_screen.dart';
import '../../features/assessment/assessment_list_screen.dart';
import '../../features/assessment/assessment_result_screen.dart';
import '../../features/assessment/assessment_run_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/sign_in_screen.dart';
import '../../features/auth/sign_up_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/contact/contact_screen.dart';
import '../../features/counsellor/counsellor_home_screen.dart';
import '../../features/deadlines/deadlines_screen.dart';
import '../../features/focus/focus_screen.dart';
import '../../features/games/games_list_screen.dart';
import '../../features/journal/journal_screen.dart';
import '../../features/games/grounding_game_screen.dart';
import '../../features/games/memory_game_screen.dart';
import '../../features/games/sequence_game_screen.dart';
import '../../features/games/stroop_game_screen.dart';
import '../../features/counsellor/counsellor_student_screen.dart';
import '../../features/library/article_screen.dart';
import '../../features/library/library_screen.dart';
import '../../features/mood/mood_history_screen.dart';
import '../../features/mood/mood_log_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/safety/safety_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/home_shell.dart';
import '../../features/relaxation/exercise_screen.dart';
import '../../features/splash/splash_screen.dart';

class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String forgot = '/forgot-password';

  static const String home = '/';
  static const String moodLog = '/mood/log';
  static const String moodHistory = '/mood/history';
  static const String assessments = '/assessment';
  static const String chat = '/chat';
  static const String safety = '/safety';
  static const String library = '/library';
  static const String appointments = '/appointments';
  static const String bookAppointment = '/appointments/book';
  static const String settings = '/settings';
  static const String focus = '/focus';
  static const String deadlines = '/deadlines';
  static const String contact = '/contact';
  static const String games = '/games';
  static const String journal = '/journal';
  static const String gameMemory = '/games/memory';
  static const String gameStroop = '/games/stroop';
  static const String gameGrounding = '/games/grounding';
  static const String gameSequence = '/games/sequence';

  static const String counsellorHome = '/counsellor';
  static const String adminHome = '/admin';
}

final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: AppRoutes.splash,
    refreshListenable: _SessionRefresh(ref),
    redirect: (BuildContext context, GoRouterState state) {
      final AsyncValue<AppUser?> session = ref.read(sessionProvider);

      if (session.isLoading) {
        return state.matchedLocation == AppRoutes.splash
            ? null
            : AppRoutes.splash;
      }

      final AppUser? user = session.value;
      final String loc = state.matchedLocation;
      final bool onPublicRoute = loc == AppRoutes.signIn ||
          loc == AppRoutes.signUp ||
          loc == AppRoutes.forgot ||
          loc == AppRoutes.onboarding;

      if (user == null) {
        if (Features.onboarding &&
            !ref.read(onboardingSeenProvider) &&
            loc != AppRoutes.onboarding) {
          return AppRoutes.onboarding;
        }
        return onPublicRoute ? null : AppRoutes.signIn;
      }

      if (onPublicRoute || loc == AppRoutes.splash) {
        return switch (user.role) {
          UserRole.counsellor => AppRoutes.counsellorHome,
          UserRole.admin => AppRoutes.adminHome,
          UserRole.student => AppRoutes.home,
        };
      }

      if (loc.startsWith(AppRoutes.counsellorHome) && !user.isCounsellor) {
        return AppRoutes.home;
      }
      if (loc.startsWith(AppRoutes.adminHome) && !user.isAdmin) {
        return AppRoutes.home;
      }
      if (loc == AppRoutes.home && !user.isStudent) {
        return user.isCounsellor
            ? AppRoutes.counsellorHome
            : AppRoutes.adminHome;
      }

      return featureGateRedirect(loc);
    },
    routes: buildAppRoutes(),
    errorBuilder: (BuildContext context, GoRouterState state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Route not found: ${state.uri}',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
});

String? featureGateRedirect(String location) {
  bool under(String prefix) =>
      location == prefix || location.startsWith('$prefix/');

  final bool off = (!Features.assessments && under(AppRoutes.assessments)) ||
      (!Features.tips && under(AppRoutes.library)) ||
      (!Features.study &&
          (under(AppRoutes.focus) || under(AppRoutes.deadlines))) ||
      (!Features.counselling &&
          (under(AppRoutes.appointments) || under(AppRoutes.contact)));

  return off ? AppRoutes.home : null;
}

class _SessionRefresh extends ChangeNotifier {
  _SessionRefresh(this._ref) {
    _ref.listen<AsyncValue<AppUser?>>(
      sessionProvider,
      (_, _) => notifyListeners(),
    );
  }

  final Ref _ref;
}

List<RouteBase> buildAppRoutes() => <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (_, _) => const SignInScreen(),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (_, _) => const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgot,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),

      GoRoute(path: AppRoutes.home, builder: (_, _) => const HomeShell()),
      GoRoute(
        path: AppRoutes.moodLog,
        builder: (_, _) => const MoodLogScreen(),
      ),
      GoRoute(
        path: AppRoutes.moodHistory,
        builder: (_, _) => const MoodHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.assessments,
        builder: (_, _) => const AssessmentListScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'run/:id',
            builder: (_, GoRouterState s) =>
                AssessmentRunScreen(assessmentId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'result/:id',
            builder: (_, GoRouterState s) =>
                AssessmentResultScreen(attemptId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(path: AppRoutes.chat, builder: (_, _) => const ChatScreen()),
      GoRoute(
        path: AppRoutes.safety,
        builder: (_, _) => const SafetyScreen(),
      ),
      GoRoute(
        path: AppRoutes.library,
        builder: (_, _) => const LibraryScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: ':id',
            builder: (_, GoRouterState s) =>
                ArticleScreen(articleId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/relax/:id',
        builder: (_, GoRouterState s) =>
            ExerciseScreen(exerciseId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.appointments,
        builder: (_, _) => const AppointmentsScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'book',
            builder: (_, _) => const BookAppointmentScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.focus,
        builder: (_, _) => const FocusScreen(),
      ),
      GoRoute(
        path: AppRoutes.deadlines,
        builder: (_, _) => const DeadlinesScreen(),
      ),
      GoRoute(
        path: AppRoutes.contact,
        builder: (_, _) => const ContactScreen(),
      ),
      GoRoute(
        path: AppRoutes.games,
        builder: (_, _) => const GamesListScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'memory',
            builder: (_, _) => const MemoryGameScreen(),
          ),
          GoRoute(
            path: 'stroop',
            builder: (_, _) => const StroopGameScreen(),
          ),
          GoRoute(
            path: 'grounding',
            builder: (_, _) => const GroundingGameScreen(),
          ),
          GoRoute(
            path: 'sequence',
            builder: (_, _) => const SequenceGameScreen(),
          ),
        ],
      ),

      GoRoute(
        path: AppRoutes.counsellorHome,
        builder: (_, _) => const CounsellorHomeScreen(),
        routes: <RouteBase>[
          GoRoute(
            path: 'student/:id',
            builder: (_, GoRouterState s) =>
                CounsellorStudentScreen(studentId: s.pathParameters['id']!),
          ),
        ],
      ),

      GoRoute(
        path: AppRoutes.journal,
        builder: (_, _) => const JournalScreen(),
      ),

      GoRoute(
        path: AppRoutes.adminHome,
        builder: (_, _) => const AdminUsersScreen(),
      ),
    
    ];
