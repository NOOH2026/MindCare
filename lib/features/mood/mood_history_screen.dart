import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/mood_entry.dart';
import '../../l10n/generated/app_localizations.dart';
import 'mood_history_row.dart';

class MoodHistoryScreen extends ConsumerWidget {
  const MoodHistoryScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    MoodEntry entry,
  ) async {
    final AppL10n l10n = AppL10n.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.moodDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );

    if (ok != true) return;
    await ref.read(moodRepositoryProvider).delete(entry.id);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final AsyncValue<List<MoodEntry>> entries = ref.watch(moodEntriesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moodHistory)),
      body: entries.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<MoodEntry> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.history,
              title: l10n.moodNoEntries,
              body: l10n.moodNoEntriesBody,
            );
          }
          return ListView.separated(
            padding: AppSpacing.screen,
            itemCount: list.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppSpacing.md),
            itemBuilder: (BuildContext context, int i) => MoodHistoryRow(
              entry: list[i],
              onDelete: () => _confirmDelete(context, ref, list[i]),
            ),
          );
        },
      ),
    );
  }
}
