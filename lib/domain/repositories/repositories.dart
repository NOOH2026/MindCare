import '../entities/app_user.dart';
import '../entities/appointment.dart';
import '../entities/article.dart';
import '../entities/assessment.dart';
import '../entities/chat_message.dart';
import '../entities/journal_entry.dart';
import '../entities/mind_game.dart';
import '../entities/mood_entry.dart';
import '../entities/relaxation.dart';

class AppException implements Exception {
  AppException(this.code, [this.message]);

  final String code;
  final String? message;

  @override
  String toString() => 'AppException($code${message == null ? '' : ': $message'})';
}

abstract class AuthRepository {
  Future<AppUser?> currentUser();
  Stream<AppUser?> watchCurrentUser();

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  });

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();
  Future<void> requestPasswordReset(String email);

  Future<void> deleteAccount(String userId);
}

abstract class MoodRepository {
  Future<List<MoodEntry>> listForUser(String userId, {int? limitDays});
  Future<MoodEntry?> entryForDay(String userId, DateTime day);

  Future<MoodEntry> upsert(MoodEntry entry);

  Future<void> delete(String entryId);

  Future<List<MoodEntry>> listSharedWithCounsellor({
    required String counsellorId,
    required String studentId,
  });
}

abstract class JournalRepository {
  Future<List<JournalEntry>> listForUser(String userId);
  Future<JournalEntry> add(String userId, String text);
  Future<void> update(String entryId, String text);
  Future<void> delete(String entryId);
}

abstract class AssessmentRepository {
  Future<List<Assessment>> listAssessments();
  Future<Assessment?> byId(String id);
  Future<List<AssessmentAttempt>> attemptsForUser(String userId);
  Future<AssessmentAttempt?> lastAttempt(String userId);
  Future<AssessmentAttempt> saveAttempt(AssessmentAttempt attempt);
}

abstract class ChatRepository {
  Future<List<ChatMessage>> history(String userId);
  Future<ChatMessage> add(ChatMessage message);
  Future<void> clear(String userId);
}

abstract class RelaxationRepository {
  Future<List<RelaxationExercise>> listExercises();
  Future<RelaxationExercise?> exerciseById(String id);
  Future<List<RelaxationSession>> sessionsForUser(String userId);
  Future<RelaxationSession> saveSession(RelaxationSession session);
}

abstract class MindGameRepository {
  Future<List<MindGameSession>> sessionsForUser(String userId);
  Future<MindGameSession> saveSession(MindGameSession session);
}

abstract class LibraryRepository {
  Future<List<Article>> listArticles({ArticleCategory? category});
  Future<Article?> articleById(String id);
}

abstract class AppointmentRepository {
  Future<List<AppUser>> listCounsellors();
  Future<List<Appointment>> forStudent(String studentId);
  Future<List<Appointment>> forCounsellor(String counsellorId);
  Future<Appointment> book(Appointment appointment);
  Future<Appointment> updateStatus(String id, AppointmentStatus status);
  Future<Appointment> addCounsellorNote(String id, String note);

  Future<List<AppUser>> studentsSharingWith(String counsellorId);

  Future<MoodShare?> shareBetween(String studentId, String counsellorId);
  Future<void> setShare({
    required String studentId,
    required String counsellorId,
    required bool active,
  });
}

abstract class AdminRepository {
  Future<List<AppUser>> listUsers();
  Future<void> setActive(String userId, bool active);
}
