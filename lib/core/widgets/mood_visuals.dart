import 'package:flutter/material.dart';

import '../../domain/entities/mood_entry.dart';
import '../../l10n/generated/app_localizations.dart';
import '../theme/accessible_tint.dart';
import '../theme/app_colors.dart';
import '../theme/motion.dart';
import '../theme/app_theme.dart';

class MoodVisuals {
  const MoodVisuals._();

  static Color color(MoodType mood) => switch (mood) {
        MoodType.happy => AppColors.moodHappy,
        MoodType.calm => AppColors.moodCalm,
        MoodType.stressed => AppColors.moodStressed,
        MoodType.anxious => AppColors.moodAnxious,
        MoodType.sad => AppColors.moodSad,
        MoodType.tired => AppColors.moodTired,
      };

  static IconData icon(MoodType mood) => switch (mood) {
        MoodType.happy => Icons.sentiment_very_satisfied_outlined,
        MoodType.calm => Icons.spa_outlined,
        MoodType.stressed => Icons.bolt_outlined,
        MoodType.anxious => Icons.waves_outlined,
        MoodType.sad => Icons.sentiment_dissatisfied_outlined,
        MoodType.tired => Icons.bedtime_outlined,
      };

  static String label(AppL10n l10n, MoodType mood) => switch (mood) {
        MoodType.happy => l10n.moodHappy,
        MoodType.calm => l10n.moodCalm,
        MoodType.stressed => l10n.moodStressed,
        MoodType.anxious => l10n.moodAnxious,
        MoodType.sad => l10n.moodSad,
        MoodType.tired => l10n.moodTired,
      };
}

class MoodChoice extends StatelessWidget {
  const MoodChoice({
    super.key,
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final MoodType mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final Color tint = MoodVisuals.color(mood);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.quick),
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.lg,
          horizontal: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? tint.withValues(alpha: 0.18)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: selected ? tint : theme.colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(MoodVisuals.icon(mood), color: tint, size: 28),
            const SizedBox(height: AppSpacing.sm),
            Text(
              MoodVisuals.label(l10n, mood),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? tint : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MoodBadge extends StatelessWidget {
  const MoodBadge({super.key, required this.mood, this.dense = false});

  final MoodType mood;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final Color surface = Theme.of(context).colorScheme.surface;
    final Color tint = MoodVisuals.color(mood);
    final Color label = tint.chipLabel(surface);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? AppSpacing.sm : AppSpacing.md,
        vertical: dense ? AppSpacing.xs : AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(MoodVisuals.icon(mood), size: dense ? 14 : 18, color: label),
          const SizedBox(width: AppSpacing.xs),
          Text(
            MoodVisuals.label(l10n, mood),
            style: TextStyle(
              color: label,
              fontSize: dense ? 12 : 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
