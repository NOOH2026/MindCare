import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:collection/collection.dart';

import '../../core/config/features.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/accessible_tint.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mood_visuals.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/mood_entry.dart';
import '../../domain/entities/student_life.dart';
import '../../domain/services/recommendation_engine.dart';
import '../../l10n/generated/app_localizations.dart';
import '../deadlines/deadlines_screen.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  String greetingAt(AppL10n l10n, String name, DateTime now) {
    final int h = now.hour;
    if (h < 5) return l10n.homeNight(name);
    if (h < 12) return l10n.homeMorning(name);
    if (h < 17) return l10n.homeAfternoon(name);
    if (h < 23) return l10n.homeEvening(name);
    return l10n.homeNight(name);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    final DateTime now = DateTime.now();

    final AppUser? user = ref.watch(currentUserProvider);
    final AsyncValue<MoodEntry?> today = ref.watch(todayMoodProvider);
    final AsyncValue<List<Recommendation>> recs =
        ref.watch(recommendationsProvider);
    final AsyncValue<List<Deadline>> deadlines = ref.watch(deadlinesProvider);
    final AsyncValue<int> streak = ref.watch(habitStreakProvider);
    final AsyncValue<List<MoodEntry>> week = ref.watch(moodEntriesProvider);

    final String firstName =
        (user?.name ?? '').split(' ').where((String s) => s.isNotEmpty).firstOrNull ?? '';

    return RefreshIndicator(
      onRefresh: () async => ref.read(dataRevisionProvider.notifier).state++,
      child: PageBody(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(greetingAt(l10n, firstName, now),
                        style: theme.textTheme.headlineSmall),
                    const SizedBox(height: AppSpacing.xs),
                    streak.maybeWhen(
                      data: (int days) => Text(
                        l10n.homeStreakDays(days),
                        style: theme.textTheme.bodySmall,
                      ),
                      orElse: () => Opacity(
                        opacity: 0,
                        child: Text(
                          l10n.homeStreakDays(0),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => context.push(AppRoutes.settings),
                icon: const Icon(Icons.settings_outlined),
                tooltip: l10n.settingsTitle,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),

          _CheckInCard(today: today),

          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: l10n.homeWeekGlance,
            trailing: TextButton(
              onPressed: () => context.push(AppRoutes.moodHistory),
              child: Text(l10n.commonSeeAll),
            ),
          ),
          SectionCard(
            onTap: () => context.push(AppRoutes.moodHistory),
            child: week.maybeWhen(
              data: (List<MoodEntry> entries) =>
                  _WeekGlance(entries: entries, today: now),
              orElse: () => const _WeekGlance(
                entries: <MoodEntry>[],
                today: null,
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xl),
          _HabitStrip(),

          if (Features.study) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(
              title: l10n.homeNextUp,
              trailing: TextButton(
                onPressed: () => context.push(AppRoutes.deadlines),
                child: Text(l10n.libraryAll),
              ),
            ),
            deadlines.maybeWhen(
              data: (List<Deadline> list) {
                final List<Deadline> soon =
                    list.where((Deadline d) => !d.isPast).take(3).toList();
                if (soon.isEmpty) {
                  return SectionCard(
                    onTap: () => context.push(AppRoutes.deadlines),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(l10n.homeNothingDue,
                              style: theme.textTheme.bodyMedium),
                        ),
                        Icon(Icons.add_circle_outline,
                            color: theme.colorScheme.primary),
                      ],
                    ),
                  );
                }
                return Column(
                  children: soon
                      .map((Deadline d) => Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _DeadlineStrip(deadline: d),
                          ))
                      .toList(),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],

          const SizedBox(height: AppSpacing.xl),
          recs.maybeWhen(
            data: (List<Recommendation> list) {
              if (list.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SectionHeader(title: l10n.homeForYou),
                  ...list.take(2).map((Recommendation r) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _RecommendationCard(recommendation: r),
                      )),
                ],
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),

          const SizedBox(height: AppSpacing.lg),
          SectionHeader(title: l10n.homeQuickActions),
          _QuickActionGrid(
            actions: <_QuickActionSpec>[
              if (Features.study)
                _QuickActionSpec(Icons.timer_outlined, l10n.focusTitle,
                    () => context.push(AppRoutes.focus)),
              if (Features.tips)
                _QuickActionSpec(Icons.menu_book_outlined, l10n.libraryTitle,
                    () => context.push(AppRoutes.library)),
              if (Features.assessments)
                _QuickActionSpec(Icons.fact_check_outlined, l10n.assessTitle,
                    () => context.push(AppRoutes.assessments)),
              _QuickActionSpec(Icons.edit_note_outlined, l10n.journalTitle,
                  () => context.push(AppRoutes.journal)),
              _QuickActionSpec(Icons.air_outlined, l10n.relaxBreathing,
                  () => context.push('/relax/box_breathing')),
              _QuickActionSpec(
                  Icons.self_improvement_outlined, l10n.relaxGrounding,
                  () => context.push('/relax/grounding_54321')),
              _QuickActionSpec(Icons.history, l10n.moodHistory,
                  () => context.push(AppRoutes.moodHistory)),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),
          Center(
            child: SafetyLink(
              label: l10n.safetyNeedHelpNow,
              onTap: () => context.push(AppRoutes.safety),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({required this.today});

  final AsyncValue<MoodEntry?> today;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final MoodEntry? entry = today.valueOrNull;

    final bool resolved = today.hasValue;

    return InkWell(
      onTap: resolved ? () => context.push(AppRoutes.moodLog) : null,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              theme.colorScheme.primary.withValues(alpha: 0.16),
              theme.colorScheme.primary.withValues(alpha: 0.05),
            ],
          ),
        ),
        child: Opacity(
          opacity: resolved ? 1 : 0,
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry == null ? l10n.homeCheckIn : l10n.homeMoodLogged,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (entry == null)
                      Text(l10n.homeTapToLog, style: theme.textTheme.bodySmall)
                    else
                      MoodBadge(mood: entry.mood),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.75),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  entry == null
                      ? Icons.add_reaction_outlined
                      : Icons.edit_outlined,
                  color: theme.colorScheme.primary,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HabitStrip extends ConsumerWidget {
  (IconData, String) _present(AppL10n l10n, DailyHabit h) => switch (h) {
        DailyHabit.loggedMood => (Icons.mood_outlined, l10n.habitLoggedMood),
        DailyHabit.sleptEnough => (Icons.bedtime_outlined, l10n.habitSleptEnough),
        DailyHabit.tookABreak => (Icons.coffee_outlined, l10n.habitTookABreak),
        DailyHabit.moved => (Icons.directions_walk_outlined, l10n.habitMoved),
        DailyHabit.focusedOnce => (Icons.timer_outlined, l10n.habitFocusedOnce),
        DailyHabit.reachedOut => (Icons.forum_outlined, l10n.habitReachedOut),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final Set<DailyHabit> ticked =
        ref.watch(todayHabitsProvider).valueOrNull ?? <DailyHabit>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(title: l10n.homeHabits),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: DailyHabit.values.map((DailyHabit h) {
            final (IconData icon, String label) = _present(l10n, h);
            final bool on = ticked.contains(h);
            return FilterChip(
              avatar: Icon(icon,
                  size: 17,
                  color: on ? theme.colorScheme.primary : null),
              label: Text(label),
              selected: on,
              showCheckmark: false,
              onSelected: (_) async {
                final AppUser? user = ref.read(currentUserProvider);
                if (user == null) return;
                final ScaffoldMessengerState messenger =
                    ScaffoldMessenger.of(context);
                try {
                  await ref
                      .read(studentLifeRepositoryProvider)
                      .toggleHabit(user.id, h, DateTime.now());
                  ref.read(dataRevisionProvider.notifier).state++;
                } catch (_) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.commonSomethingWrong)),
                  );
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _WeekGlance extends StatelessWidget {
  const _WeekGlance({required this.entries, required this.today});

  final List<MoodEntry> entries;

  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    final DateTime? anchor =
        today == null ? null : MoodEntry.dayOf(today!);

    final Map<String, MoodEntry> byDay = <String, MoodEntry>{
      for (final MoodEntry e in entries)
        MoodEntry.dateKey(MoodEntry.dayOf(e.entryDate)): e,
    };

    final List<DateTime?> days = List<DateTime?>.generate(
      7,
      (int i) => anchor?.subtract(Duration(days: 6 - i)),
    );

    final List<MoodEntry?> found = days
        .map((DateTime? d) =>
            d == null ? null : byDay[MoodEntry.dateKey(d)])
        .toList();

    return Column(
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int i = 0; i < days.length; i++)
              Expanded(
                child: Column(
                  children: <Widget>[
                    _MoodDot(mood: found[i]?.mood),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      days[i] == null ? '' : '${days[i]!.day}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
        if (anchor != null && found.every((MoodEntry? e) => e == null))
          ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.homeWeekEmpty,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
      ],
    );
  }
}

class _MoodDot extends StatelessWidget {
  const _MoodDot({required this.mood});

  final MoodType? mood;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final MoodType? m = mood;

    if (m == null) {
      return Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.colorScheme.outline, width: 1.4),
        ),
      );
    }

    final Color tint = MoodVisuals.color(m);
    final Color label = tint.chipLabel(theme.colorScheme.surface);

    return Semantics(
      label: MoodVisuals.label(l10n, m),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tint.withValues(alpha: 0.16),
        ),
        child: Icon(MoodVisuals.icon(m), size: 16, color: label),
      ),
    );
  }
}

class _DeadlineStrip extends StatelessWidget {
  const _DeadlineStrip({required this.deadline});

  final Deadline deadline;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final int days = deadline.daysLeft();
    final Color tint = deadlineUrgencyColor(days, theme.colorScheme);

    return SectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push(AppRoutes.deadlines),
      child: Row(
        children: <Widget>[
          Icon(deadlineKindIcon(deadline.kind), color: tint, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              deadline.title,
              style: theme.textTheme.bodyLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Text(
              days == 0
                  ? l10n.deadlineDueToday
                  : '$days ${days == 1 ? l10n.deadlineDay : l10n.deadlineDays}',
              style: TextStyle(
                color: tint,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.recommendation});

  final Recommendation recommendation;

  (IconData, String, String) _present(AppL10n l10n) =>
      switch (recommendation.kind) {
        RecommendationKind.logMood =>
          (Icons.add_reaction_outlined, l10n.moodTitle, AppRoutes.moodLog),
        RecommendationKind.breathing =>
          (Icons.air_outlined, l10n.relaxBreathing, '/relax/box_breathing'),
        RecommendationKind.grounding => (
            Icons.spa_outlined,
            l10n.relaxGrounding,
            '/relax/grounding_54321'
          ),
        RecommendationKind.readArticle =>
          (Icons.menu_book_outlined, l10n.libraryTitle, AppRoutes.library),
        RecommendationKind.takeAssessment =>
          (Icons.fact_check_outlined, l10n.assessTitle, AppRoutes.assessments),
        RecommendationKind.bookAppointment => (
            Icons.event_available_outlined,
            l10n.apptBook,
            AppRoutes.bookAppointment
          ),
        RecommendationKind.focusSession =>
          (Icons.timer_outlined, l10n.focusTitle, AppRoutes.focus),
        RecommendationKind.planDeadline => (
            Icons.event_note_outlined,
            l10n.deadlinesTitle,
            AppRoutes.deadlines
          ),
        RecommendationKind.takeABreak =>
          (Icons.coffee_outlined, l10n.relaxTitle, '/relax/body_scan'),
      };

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final (IconData icon, String title, String route) = _present(l10n);

    return SectionCard(
      onTap: () => context.push(route),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 22),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(recommendation.reason(arabic),
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: theme.colorScheme.outline),
        ],
      ),
    );
  }
}

class _QuickActionSpec {
  const _QuickActionSpec(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;

  final VoidCallback onTap;
}

class _QuickActionGrid extends StatelessWidget {
  const _QuickActionGrid({required this.actions});

  final List<_QuickActionSpec> actions;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < actions.length; i += 2) {
      final _QuickActionSpec first = actions[i];
      final _QuickActionSpec? second =
          i + 1 < actions.length ? actions[i + 1] : null;
      rows.add(Padding(
        padding: EdgeInsets.only(
            bottom: i + 2 < actions.length ? AppSpacing.md : 0),
        child: Row(
          children: <Widget>[
            Expanded(child: _QuickAction(spec: first)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: second == null
                  ? const SizedBox.shrink()
                  : _QuickAction(spec: second),
            ),
          ],
        ),
      ));
    }
    return Column(children: rows);
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.spec});

  final _QuickActionSpec spec;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final IconData icon = spec.icon;
    final String label = spec.label;
    return SectionCard(
      onTap: spec.onTap,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.md,
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.primary, size: 26),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
