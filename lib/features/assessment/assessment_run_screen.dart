import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import 'package:collection/collection.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/assessment.dart';
import '../../domain/services/scoring_service.dart';
import '../../l10n/generated/app_localizations.dart';

class AssessmentRunScreen extends ConsumerStatefulWidget {
  const AssessmentRunScreen({super.key, required this.assessmentId});

  final String assessmentId;

  @override
  ConsumerState<AssessmentRunScreen> createState() =>
      _AssessmentRunScreenState();
}

class _AssessmentRunScreenState extends ConsumerState<AssessmentRunScreen> {
  static const Uuid _uuid = Uuid();

  final Map<String, int> _answers = <String, int>{};
  int _index = 0;
  bool _busy = false;

  Future<void> _finish(Assessment assessment) async {
    final AppUser? user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _busy = true);

    final ScoringResult result =
        ref.read(scoringServiceProvider).score(assessment, _answers);

    final AssessmentAttempt attempt = AssessmentAttempt(
      id: _uuid.v4(),
      userId: user.id,
      assessmentId: assessment.id,
      totalScore: result.totalScore,
      maxScore: result.maxScore,
      band: result.band,
      takenAt: DateTime.now(),
      riskFlagged: result.riskFlagged,
      answers: Map<String, int>.of(_answers),
    );

    await ref.read(assessmentRepositoryProvider).saveAttempt(attempt);
    ref.read(dataRevisionProvider.notifier).state++;

    if (!mounted) return;

    if (attempt.riskFlagged) {
      context.go(AppRoutes.safety);
      return;
    }

    context.pushReplacement('/assessment/result/${attempt.id}');
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';

    final AsyncValue<List<Assessment>> all = ref.watch(assessmentsProvider);

    return all.when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (Object e, _) =>
          Scaffold(body: ErrorView(message: l10n.commonSomethingWrong)),
      data: (List<Assessment> list) {
        final Assessment? assessment = list
            .where((Assessment a) => a.id == widget.assessmentId)
            .firstOrNull;

        if (assessment == null) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(message: l10n.commonSomethingWrong),
          );
        }

        final AssessmentQuestion q = assessment.questions[_index];
        final int? chosen = _answers[q.id];
        final bool isLast = _index == assessment.questions.length - 1;

        return Scaffold(
          appBar: AppBar(
            title: Text(arabic ? assessment.titleAr : assessment.titleEn),
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                LinearProgressIndicator(
                  value: (_index + 1) / assessment.questions.length,
                  minHeight: 4,
                ),
                Expanded(
                  child: ListView(
                    padding: AppSpacing.screen,
                    children: <Widget>[
                      Text(
                        l10n.assessQuestionOf(
                            _index + 1, assessment.questions.length),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(arabic ? q.textAr : q.textEn,
                          style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.xxl),

                      ...q.options.map((AnswerOption o) {
                        final bool selected = chosen == o.value;
                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppSpacing.md),
                          child: InkWell(
                            onTap: () =>
                                setState(() => _answers[q.id] = o.value),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: BoxDecoration(
                                color: selected
                                    ? theme.colorScheme.primary
                                        .withValues(alpha: 0.12)
                                    : theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMd),
                                border: Border.all(
                                  color: selected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outline,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    selected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: selected
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.outline,
                                    size: 22,
                                  ),
                                  const SizedBox(width: AppSpacing.lg),
                                  Expanded(
                                    child: Text(
                                      arabic ? o.labelAr : o.labelEn,
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: <Widget>[
                      if (_index > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _index--),
                            child: Text(l10n.commonBack),
                          ),
                        ),
                      if (_index > 0) const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: chosen == null || _busy
                              ? null
                              : () {
                                  if (isLast) {
                                    _finish(assessment);
                                  } else {
                                    setState(() => _index++);
                                  }
                                },
                          child: _busy
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.2),
                                )
                              : Text(isLast
                                  ? l10n.commonDone
                                  : l10n.commonNext),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
