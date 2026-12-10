import '../../domain/services/recommendation_engine.dart';

class Features {
  const Features._();

  static const bool assessments = false;

  static const bool counselling = false;

  static const bool tips = false;

  static const bool onboarding = false;

  static const bool arabic = true;

  static const bool admin = false;

  static const bool study = false;

  static bool allows(RecommendationKind kind) => switch (kind) {
        RecommendationKind.logMood => true,
        RecommendationKind.breathing => true,
        RecommendationKind.grounding => true,
        RecommendationKind.takeABreak => true,
        RecommendationKind.readArticle => tips,
        RecommendationKind.takeAssessment => assessments,
        RecommendationKind.bookAppointment => counselling,
        RecommendationKind.focusSession => study,
        RecommendationKind.planDeadline => study,
      };
}
