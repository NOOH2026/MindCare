import 'package:flutter/material.dart';

import '../../core/theme/accessible_tint.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/appointment.dart';
import '../../l10n/generated/app_localizations.dart';

String appointmentStatusLabel(AppL10n l10n, AppointmentStatus s) =>
    switch (s) {
      AppointmentStatus.pending => l10n.apptStatusPending,
      AppointmentStatus.confirmed => l10n.apptStatusConfirmed,
      AppointmentStatus.completed => l10n.apptStatusCompleted,
      AppointmentStatus.cancelled => l10n.apptStatusCancelled,
    };

Color appointmentStatusColor(AppointmentStatus s) => switch (s) {
      AppointmentStatus.pending => AppColors.caution,
      AppointmentStatus.confirmed => AppColors.positive,
      AppointmentStatus.completed => AppColors.primary,
      AppointmentStatus.cancelled => AppColors.moodTired,
    };

String formatSlot(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} · '
      '${two(dt.hour)}:${two(dt.minute)}';
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final Color surface = Theme.of(context).colorScheme.surface;
    final Color tint = appointmentStatusColor(status);
    final Color label = tint.chipLabel(surface);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Text(
        appointmentStatusLabel(l10n, status),
        style: TextStyle(
          color: label,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
