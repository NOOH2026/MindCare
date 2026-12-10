import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/student_life.dart';
import '../../l10n/generated/app_localizations.dart';

String deadlineKindLabel(AppL10n l10n, DeadlineKind k) => switch (k) {
      DeadlineKind.exam => l10n.deadlineExam,
      DeadlineKind.assignment => l10n.deadlineAssignment,
      DeadlineKind.project => l10n.deadlineProject,
      DeadlineKind.presentation => l10n.deadlinePresentation,
      DeadlineKind.other => l10n.deadlineOther,
    };

IconData deadlineKindIcon(DeadlineKind k) => switch (k) {
      DeadlineKind.exam => Icons.school_outlined,
      DeadlineKind.assignment => Icons.assignment_outlined,
      DeadlineKind.project => Icons.science_outlined,
      DeadlineKind.presentation => Icons.co_present_outlined,
      DeadlineKind.other => Icons.push_pin_outlined,
    };

Color deadlineUrgencyColor(int daysLeft, ColorScheme scheme) {
  if (daysLeft <= 1) return AppColors.caution;
  if (daysLeft <= 3) return AppColors.moodStressed;
  if (daysLeft <= 7) return scheme.primary;
  return AppColors.moodTired;
}

class DeadlinesScreen extends ConsumerWidget {
  const DeadlinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final AsyncValue<List<Deadline>> items = ref.watch(deadlinesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.deadlinesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l10n.deadlineAdd),
      ),
      body: items.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<Deadline> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.event_note_outlined,
              title: l10n.deadlinesEmpty,
              body: l10n.deadlinesEmptyBody,
              action: FilledButton.icon(
                onPressed: () => _showAddSheet(context, ref),
                icon: const Icon(Icons.add),
                label: Text(l10n.deadlineAdd),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (BuildContext context, int i) =>
                _DeadlineCard(deadline: list[i]),
          );
        },
      ),
    );
  }
}

class _DeadlineCard extends ConsumerWidget {
  const _DeadlineCard({required this.deadline});

  final Deadline deadline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final int days = deadline.daysLeft();
    final Color tint = deadlineUrgencyColor(days, theme.colorScheme);

    return SectionCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Column(
              children: <Widget>[
                Text(
                  days < 0 ? '—' : '$days',
                  style: theme.textTheme.headlineSmall?.copyWith(color: tint),
                ),
                Text(
                  days == 1 ? l10n.deadlineDay : l10n.deadlineDays,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: tint, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(deadline.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Icon(deadlineKindIcon(deadline.kind),
                        size: 14, color: theme.colorScheme.outline),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        deadline.course == null
                            ? deadlineKindLabel(l10n, deadline.kind)
                            : '${deadlineKindLabel(l10n, deadline.kind)} · ${deadline.course}',
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.deadlineDone,
            icon: const Icon(Icons.check_circle_outline),
            onPressed: () async {
              await ref
                  .read(studentLifeRepositoryProvider)
                  .setDeadlineDone(deadline.id, true);
              ref.read(dataRevisionProvider.notifier).state++;
            },
          ),
        ],
      ),
    );
  }
}

Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
  final AppL10n l10n = AppL10n.of(context);
  final TextEditingController title = TextEditingController();
  final TextEditingController course = TextEditingController();
  DeadlineKind kind = DeadlineKind.exam;
  DateTime due = DateTime.now().add(const Duration(days: 7));

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext ctx) => StatefulBuilder(
      builder: (BuildContext ctx, StateSetter setLocal) => Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.lg,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l10n.deadlineAdd,
                  style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.lg),

              TextField(
                controller: title,
                autofocus: true,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: l10n.deadlineWhat,
                  hintText: l10n.deadlineWhatHint,
                ),
              ),
              TextField(
                controller: course,
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: l10n.deadlineCourse,
                  hintText: l10n.deadlineCourseHint,
                ),
              ),

              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                children: DeadlineKind.values
                    .map((DeadlineKind k) => ChoiceChip(
                          avatar: Icon(deadlineKindIcon(k), size: 17),
                          label: Text(deadlineKindLabel(l10n, k)),
                          selected: kind == k,
                          onSelected: (_) => setLocal(() => kind = k),
                        ))
                    .toList(),
              ),

              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  '${due.year}-${due.month.toString().padLeft(2, '0')}'
                  '-${due.day.toString().padLeft(2, '0')}',
                ),
                onPressed: () async {
                  final DateTime? picked = await showDatePicker(
                    context: ctx,
                    initialDate: due,
                    firstDate: DateTime.now(),
                    lastDate:
                        DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setLocal(() => due = picked);
                },
              ),

              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () async {
                  final String text = title.text.trim();
                  if (text.isEmpty) return;

                  final AppUser? user = ref.read(currentUserProvider);
                  if (user == null) return;

                  await ref
                      .read(studentLifeRepositoryProvider)
                      .saveDeadline(Deadline(
                        id: const Uuid().v4(),
                        userId: user.id,
                        title: text,
                        kind: kind,
                        dueAt: DateTime(due.year, due.month, due.day),
                        createdAt: DateTime.now(),
                        course: course.text.trim().isEmpty
                            ? null
                            : course.text.trim(),
                      ));

                  ref.read(dataRevisionProvider.notifier).state++;
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text(l10n.commonSave),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    ),
  );

  title.dispose();
  course.dispose();
}
