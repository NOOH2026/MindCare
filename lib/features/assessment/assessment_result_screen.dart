import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:collection/collection.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/assessment.dart';
import '../../l10n/generated/app_localizations.dart';
import 'band_visuals.dart';

class AssessmentResultScreen extends ConsumerWidget {
  const AssessmentResultScreen({super.key, required this.attemptId});

  final String attemptId;

  List<String> _suggestions(AppL10n l10n, ScoreBand band, bool arabic) {
    return switch (band) {
      ScoreBand.low => arabic
          ? <String>[
              'واصِل ما تفعله — فالمتابعة المنتظمة هي ما يجعل الأنماط مرئية.',
              'سجّل حالتك يوميًّا ولو كان اليوم عاديًّا.',
            ]
          : <String>[
              'Keep doing what you are doing — regular logging is what makes patterns visible.',
              'Log your mood even on ordinary days.',
            ],
      ScoreBand.mild => arabic
          ? <String>[
              'جرّب تمرين تنفّسٍ قصيرًا في الأيّام المزدحمة.',
              'اقرأ شيئًا قصيرًا عن إدارة الضغط الدراسي.',
              'انتبِه لنومك — فهو أوّل ما يتأثّر وآخر ما نلاحظه.',
            ]
          : <String>[
              'Try a short breathing exercise on busy days.',
              'Read something short about managing study pressure.',
              'Watch your sleep — it is the first thing affected and the last thing noticed.',
            ],
      ScoreBand.moderate => arabic
          ? <String>[
              'قد يفيدك التحدّث مع مرشد — وهي خطوة عاديّة لا ملاذ أخير.',
              'مارِس تمرينًا يوميًّا هذا الأسبوع.',
              'أعِد الفحص بعد أسبوعين وقارِن.',
            ]
          : <String>[
              'Talking to a counsellor may help — an ordinary step, not a last resort.',
              'Practise one exercise a day this week.',
              'Retake this check in two weeks and compare.',
            ],
      ScoreBand.high => arabic
          ? <String>[
              'نوصي بحجز موعد مع مركز الإرشاد في جامعتك.',
              'أخبِر شخصًا تثق به بما تمرّ به.',
              'تذكّر أنّ هذا فحصٌ تعليميّ — والمختصّ وحده يستطيع التقييم الحقيقي.',
            ]
          : <String>[
              'Consider booking a session with your university counselling centre.',
              'Tell someone you trust what you have been going through.',
              'Remember this is an educational check — only a professional can properly assess.',
            ],
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';

    final AsyncValue<List<AssessmentAttempt>> attempts =
        ref.watch(attemptsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.assessResultTitle)),
      body: attempts.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<AssessmentAttempt> list) {
          final AssessmentAttempt? attempt = list
              .where((AssessmentAttempt a) => a.id == attemptId)
              .firstOrNull;

          if (attempt == null) {
            return ErrorView(message: l10n.commonSomethingWrong);
          }

          final List<String> tips =
              _suggestions(l10n, attempt.band, arabic);

          return PageBody(
            children: <Widget>[
              Center(
                child: Column(
                  children: <Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    BandChip(band: attempt.band, large: true),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      l10n.assessScore(attempt.totalScore, attempt.maxScore),
                      style: theme.textTheme.displaySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: attempt.maxScore == 0
                      ? 0
                      : attempt.totalScore / attempt.maxScore,
                  minHeight: 10,
                  backgroundColor:
                      theme.colorScheme.outline.withValues(alpha: 0.3),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    BandVisuals.color(attempt.band),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),
              DisclaimerNote(
                text: l10n.assessNotDiagnosis,
                icon: Icons.shield_outlined,
              ),

              const SizedBox(height: AppSpacing.xl),
              SectionHeader(title: l10n.assessSuggestions),
              ...tips.map(
                (String t) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.check_circle_outline,
                          size: 19, color: theme.colorScheme.primary),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child:
                            Text(t, style: theme.textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),

              if (attempt.band == ScoreBand.moderate ||
                  attempt.band == ScoreBand.high) ...<Widget>[
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: () => context.push(AppRoutes.bookAppointment),
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(l10n.assessTalkToSomeone),
                ),
              ],

              const SizedBox(height: AppSpacing.lg),
              OutlinedButton(
                onPressed: () => context.go(AppRoutes.home),
                child: Text(l10n.commonDone),
              ),
            ],
          );
        },
      ),
    );
  }
}
