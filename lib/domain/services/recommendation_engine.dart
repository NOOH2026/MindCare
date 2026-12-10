import 'package:collection/collection.dart';

import '../entities/assessment.dart';
import '../entities/mood_entry.dart';
import '../entities/relaxation.dart';
import '../entities/student_life.dart';

enum RecommendationKind {
  logMood,
  breathing,
  grounding,
  readArticle,
  takeAssessment,
  bookAppointment,

  focusSession,
  planDeadline,
  takeABreak,
}

class Recommendation {
  const Recommendation({
    required this.ruleCode,
    required this.kind,
    required this.reasonEn,
    required this.reasonAr,
    required this.priority,
    this.payloadId,
  });

  final String ruleCode;

  final RecommendationKind kind;
  final String reasonEn;
  final String reasonAr;

  final int priority;

  final String? payloadId;

  String reason(bool arabic) => arabic ? reasonAr : reasonEn;
}

class RecommendationInput {
  const RecommendationInput({
    required this.recentMoods,
    required this.lastAttempt,
    required this.recentSessions,
    required this.now,
    this.deadlines = const <Deadline>[],
    this.focusSessions = const <FocusSession>[],
  });

  final List<MoodEntry> recentMoods;
  final AssessmentAttempt? lastAttempt;
  final List<RelaxationSession> recentSessions;
  final DateTime now;

  final List<Deadline> deadlines;
  final List<FocusSession> focusSessions;
}

class RecommendationEngine {
  const RecommendationEngine();

  List<Recommendation> evaluate(RecommendationInput input) {
    final List<Recommendation> out = <Recommendation>[];

    final DateTime today = MoodEntry.dayOf(input.now);
    final bool loggedToday = input.recentMoods.any(
      (MoodEntry e) => MoodEntry.dayOf(e.entryDate) == today,
    );

    if (!loggedToday) {
      out.add(const Recommendation(
        ruleCode: 'R1_NO_ENTRY_TODAY',
        kind: RecommendationKind.logMood,
        reasonEn: 'You have not logged how you feel today.',
        reasonAr: 'لم تسجّل كيف تشعر اليوم.',
        priority: 40,
      ));
    }

    final AssessmentAttempt? last = input.lastAttempt;
    if (last != null &&
        (last.band == ScoreBand.moderate || last.band == ScoreBand.high)) {
      out.add(Recommendation(
        ruleCode: 'R2_ASSESSMENT_${last.band.name.toUpperCase()}',
        kind: RecommendationKind.bookAppointment,
        reasonEn:
            'Your last self-check came back in the ${last.band.name} range.',
        reasonAr: 'جاء فحصُك الأخير في النطاق '
            '${last.band == ScoreBand.high ? 'المرتفع' : 'المتوسّط'}.',
        priority: 90,
      ));
    }

    if (_decliningRun(input.recentMoods) >= 3) {
      out.add(const Recommendation(
        ruleCode: 'R3_LOW_RUN_3_DAYS',
        kind: RecommendationKind.bookAppointment,
        reasonEn:
            'Your mood has been low for three days or more in a row.',
        reasonAr: 'حالتُك منخفضةٌ ثلاثةَ أيّامٍ متتاليةً أو أكثر.',
        priority: 85,
      ));
    }

    final MoodEntry? todayEntry = input.recentMoods
        .where((MoodEntry e) => MoodEntry.dayOf(e.entryDate) == today)
        .firstOrNull;
    if (todayEntry != null &&
        (todayEntry.mood == MoodType.stressed ||
            todayEntry.mood == MoodType.anxious)) {
      out.add(const Recommendation(
        ruleCode: 'R4_TODAY_TENSE',
        kind: RecommendationKind.breathing,
        reasonEn: 'You logged feeling tense today.',
        reasonAr: 'سجّلتَ اليومَ شعورًا بالتوتّر.',
        priority: 70,
      ));
    }

    if (todayEntry != null &&
        (todayEntry.mood == MoodType.sad || todayEntry.mood == MoodType.tired)) {
      out.add(const Recommendation(
        ruleCode: 'R5_TODAY_LOW',
        kind: RecommendationKind.readArticle,
        reasonEn: 'Something short to read, for a heavy day.',
        reasonAr: 'قراءةٌ قصيرة، ليومٍ ثقيل.',
        priority: 60,
      ));
    }

    final bool practisedThisWeek = input.recentSessions.any(
      (RelaxationSession s) =>
          input.now.difference(s.startedAt).inDays < 7 && s.completed,
    );
    if (!practisedThisWeek) {
      out.add(const Recommendation(
        ruleCode: 'R6_NO_PRACTICE_7D',
        kind: RecommendationKind.grounding,
        reasonEn: 'You have not practised an exercise this week.',
        reasonAr: 'لم تمارس تمرينًا هذا الأسبوع.',
        priority: 35,
      ));
    }

    final bool assessmentStale = last == null ||
        input.now.difference(last.takenAt).inDays >= 14;
    if (assessmentStale) {
      out.add(Recommendation(
        ruleCode: 'R7_ASSESSMENT_DUE',
        kind: RecommendationKind.takeAssessment,
        reasonEn: last == null
            ? 'A short self-check can help you notice patterns.'
            : 'It has been two weeks since your last self-check.',
        reasonAr: last == null
            ? 'فحصٌ ذاتيٌّ قصير يساعدك على ملاحظة أنماطك.'
            : 'مرّ أسبوعان على فحصك الأخير.',
        priority: 30,
      ));
    }

    final List<Deadline> open = input.deadlines
        .where((Deadline d) => !d.done && !d.isPastAt(input.now))
        .toList()
      ..sort((Deadline a, Deadline b) => a.dueAt.compareTo(b.dueAt));

    final Deadline? next = open.firstOrNull;

    if (next != null &&
        next.kind == DeadlineKind.exam &&
        next.daysLeft(input.now) <= 3) {
      final int days = next.daysLeft(input.now);
      out.add(Recommendation(
        ruleCode: 'R8_EXAM_IN_${days}D',
        kind: RecommendationKind.focusSession,
        reasonEn: days == 0
            ? '${next.title} is today. A short focused block beats re-reading.'
            : 'Only $days day${days == 1 ? '' : 's'} until ${next.title}.',
        reasonAr: days == 0
            ? '${next.title} اليوم. جلسةُ تركيزٍ قصيرة خيرٌ من إعادة القراءة.'
            : 'باقي $days ${days == 1 ? 'يوم' : 'أيّام'} على ${next.title}.',
        priority: 95,
        payloadId: next.id,
      ));
    }

    if (next != null &&
        next.kind != DeadlineKind.exam &&
        next.daysLeft(input.now) <= 2) {
      out.add(Recommendation(
        ruleCode: 'R9_DEADLINE_CLOSE',
        kind: RecommendationKind.focusSession,
        reasonEn: '${next.title} is due soon. Start with one 25-minute block.',
        reasonAr: '${next.title} موعده قريب. ابدأ بجلسةٍ واحدة من ٢٥ دقيقة.',
        priority: 80,
        payloadId: next.id,
      ));
    }

    final bool focusedToday = input.focusSessions.any((FocusSession s) =>
        MoodEntry.dayOf(s.startedAt) == today && s.completed);
    if (open.isNotEmpty && !focusedToday) {
      out.add(const Recommendation(
        ruleCode: 'R10_NO_FOCUS_TODAY',
        kind: RecommendationKind.focusSession,
        reasonEn: 'You have work coming up and no focus session today yet.',
        reasonAr: 'عندك أعمالٌ قادمة ولم تبدأ جلسة تركيزٍ اليوم.',
        priority: 50,
      ));
    }

    if (input.deadlines.isEmpty) {
      out.add(const Recommendation(
        ruleCode: 'R11_NO_DEADLINES',
        kind: RecommendationKind.planDeadline,
        reasonEn: 'Add your exams and deadlines so nothing creeps up on you.',
        reasonAr: 'أضِف امتحاناتك ومواعيدك حتى لا يفاجئك شيء.',
        priority: 45,
      ));
    }

    final int focusMinutesToday = input.focusSessions
        .where((FocusSession s) => MoodEntry.dayOf(s.startedAt) == today)
        .fold<int>(0, (int sum, FocusSession s) => sum + s.focusedMinutes);
    if (focusMinutesToday >= 120) {
      out.add(Recommendation(
        ruleCode: 'R12_LONG_STUDY_DAY',
        kind: RecommendationKind.takeABreak,
        reasonEn:
            'You have focused for $focusMinutesToday minutes today. Take a real break.',
        reasonAr: 'ركّزتَ $focusMinutesToday دقيقةً اليوم. خُذ استراحةً حقيقيّة.',
        priority: 75,
      ));
    }

    out.sort((Recommendation a, Recommendation b) =>
        b.priority.compareTo(a.priority));
    return out;
  }

  Recommendation? top(RecommendationInput input) =>
      evaluate(input).firstOrNull;

  int _decliningRun(List<MoodEntry> moods) {
    if (moods.isEmpty) return 0;

    final List<MoodEntry> sorted = List<MoodEntry>.of(moods)
      ..sort((MoodEntry a, MoodEntry b) => b.entryDate.compareTo(a.entryDate));

    int run = 0;
    DateTime? previousDay;

    for (final MoodEntry entry in sorted) {
      final DateTime day = MoodEntry.dayOf(entry.entryDate);
      if (previousDay != null && previousDay.difference(day).inDays != 1) {
        break;
      }
      if (entry.mood.score > 2) break;
      run++;
      previousDay = day;
    }

    return run;
  }
}
