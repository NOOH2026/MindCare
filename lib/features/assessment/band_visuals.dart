import 'package:flutter/material.dart';

import '../../core/theme/accessible_tint.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/assessment.dart';
import '../../l10n/generated/app_localizations.dart';

class BandVisuals {
  const BandVisuals._();

  static Color color(ScoreBand band) => switch (band) {
        ScoreBand.low => AppColors.positive,
        ScoreBand.mild => AppColors.moodCalm,
        ScoreBand.moderate => AppColors.caution,
        ScoreBand.high => AppColors.primary,
      };

  static String label(AppL10n l10n, ScoreBand band) => switch (band) {
        ScoreBand.low => l10n.assessBandLow,
        ScoreBand.mild => l10n.assessBandMild,
        ScoreBand.moderate => l10n.assessBandModerate,
        ScoreBand.high => l10n.assessBandHigh,
      };
}

class BandChip extends StatelessWidget {
  const BandChip({super.key, required this.band, this.large = false});

  final ScoreBand band;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final Color surface = Theme.of(context).colorScheme.surface;
    final Color tint = BandVisuals.color(band);
    final Color label = tint.chipLabel(surface);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? AppSpacing.lg : AppSpacing.md,
        vertical: large ? AppSpacing.md : AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Text(
        BandVisuals.label(l10n, band),
        style: TextStyle(
          color: label,
          fontWeight: FontWeight.w700,
          fontSize: large ? 16 : 13,
        ),
      ),
    );
  }
}
