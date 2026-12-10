import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mood_visuals.dart';
import '../../domain/entities/mood_entry.dart';
import '../../l10n/generated/app_localizations.dart';

class MoodHistoryRow extends StatelessWidget {
  const MoodHistoryRow({super.key, required this.entry, this.onDelete});

  final MoodEntry entry;
  final VoidCallback? onDelete;

  String _dayLabel(AppL10n l10n) {
    final DateTime today = MoodEntry.dayOf(DateTime.now());
    final DateTime day = MoodEntry.dayOf(entry.entryDate);
    final int diff = today.difference(day).inDays;
    if (diff == 0) return l10n.commonToday;
    if (diff == 1) return l10n.commonYesterday;
    return MoodEntry.dateKey(day);
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return SectionCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    MoodBadge(mood: entry.mood, dense: true),
                    const SizedBox(width: AppSpacing.sm),
                    Text(_dayLabel(l10n),
                        style: theme.textTheme.bodySmall),
                  ],
                ),
                if (entry.note != null && entry.note!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  Text(entry.note!, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20),
              tooltip: l10n.commonDelete,
            ),
        ],
      ),
    );
  }
}
