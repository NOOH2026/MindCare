import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/assessment.dart';
import '../../l10n/generated/app_localizations.dart';
import 'band_visuals.dart';

class AssessmentListScreen extends ConsumerWidget {
  const AssessmentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';

    final AsyncValue<List<Assessment>> items = ref.watch(assessmentsProvider);
    final AsyncValue<List<AssessmentAttempt>> attempts =
        ref.watch(attemptsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.assessTitle)),
      body: items.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<Assessment> list) => PageBody(
          children: <Widget>[
            Text(l10n.assessSubtitle, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            DisclaimerNote(text: l10n.assessNotDiagnosis),
            const SizedBox(height: AppSpacing.xl),

            ...list.map((Assessment a) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: SectionCard(
                    onTap: () =>
                        context.push('/assessment/run/${a.id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(arabic ? a.titleAr : a.titleEn,
                                  style: theme.textTheme.titleMedium),
                            ),
                            Icon(Icons.chevron_right,
                                color: theme.colorScheme.outline),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          arabic ? a.descriptionAr : a.descriptionEn,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: <Widget>[
                            Icon(Icons.help_outline,
                                size: 15, color: theme.colorScheme.outline),
                            const SizedBox(width: AppSpacing.xs),
                            Text('${a.questions.length}',
                                style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),

            const SizedBox(height: AppSpacing.lg),
            SectionHeader(title: l10n.assessHistory),
            attempts.maybeWhen(
              data: (List<AssessmentAttempt> history) {
                if (history.isEmpty) {
                  return Text(l10n.assessNoHistory,
                      style: theme.textTheme.bodySmall);
                }
                return Column(
                  children: history
                      .take(8)
                      .map((AssessmentAttempt a) => Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: SectionCard(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              onTap: () =>
                                  context.push('/assessment/result/${a.id}'),
                              child: Row(
                                children: <Widget>[
                                  BandChip(band: a.band),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Text(
                                      '${a.totalScore}/${a.maxScore}',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                    a.takenAt
                                        .toIso8601String()
                                        .substring(0, 10),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ))
                      .toList(),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
