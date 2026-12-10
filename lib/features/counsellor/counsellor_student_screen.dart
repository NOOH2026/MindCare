import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/mood_entry.dart';
import '../../l10n/generated/app_localizations.dart';
import '../appointments/appointment_providers.dart';
import '../mood/mood_history_row.dart';
import '../mood/mood_week_chart.dart';

final FutureProviderFamily<List<MoodEntry>, String> sharedMoodProvider =
    FutureProvider.family<List<MoodEntry>, String>(
        (Ref ref, String studentId) async {
  ref.watch(dataRevisionProvider);
  final AppUser? me = ref.watch(currentUserProvider);
  if (me == null || !me.isCounsellor) return const <MoodEntry>[];

  return ref.watch(moodRepositoryProvider).listSharedWithCounsellor(
        counsellorId: me.id,
        studentId: studentId,
      );
});

class CounsellorStudentScreen extends ConsumerWidget {
  const CounsellorStudentScreen({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    final AsyncValue<List<AppUser>> students =
        ref.watch(sharingStudentsProvider);
    final AsyncValue<List<MoodEntry>> moods =
        ref.watch(sharedMoodProvider(studentId));

    final AppUser? student = students.valueOrNull
        ?.where((AppUser s) => s.id == studentId)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(student?.name ?? '')),
      body: moods.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<MoodEntry> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.lock_outline,
              title: l10n.counsellorNotShared,
              body: l10n.apptShareMoodBody,
            );
          }

          return PageBody(
            children: <Widget>[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.progressWeeklyMood,
                        style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.lg),
                    MoodWeekChart(entries: list),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              SectionHeader(title: l10n.counsellorSharedMood),
              ...list.take(30).map((MoodEntry e) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: MoodHistoryRow(entry: e),
                  )),
            ],
          );
        },
      ),
    );
  }
}
