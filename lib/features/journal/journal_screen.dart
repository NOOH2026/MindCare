import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/journal_entry.dart';
import '../../domain/repositories/repositories.dart';
import '../../l10n/generated/app_localizations.dart';

class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  Future<void> _write(
    BuildContext context,
    WidgetRef ref, {
    JournalEntry? existing,
  }) async {
    final String? text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => _WriteSheet(initial: existing?.text),
    );
    if (text == null || text.trim().isEmpty) return;

    final AppUser? user = ref.read(currentUserProvider);
    if (user == null) return;

    final JournalRepository repo = ref.read(journalRepositoryProvider);
    if (existing == null) {
      await repo.add(user.id, text);
    } else {
      await repo.update(existing.id, text);
    }
    ref.read(dataRevisionProvider.notifier).state++;
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    JournalEntry entry,
  ) async {
    final AppL10n l10n = AppL10n.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        content: Text(l10n.journalDeleteConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(journalRepositoryProvider).delete(entry.id);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<JournalEntry>> entries = ref.watch(journalProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.journalTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _write(context, ref),
        icon: const Icon(Icons.edit_outlined),
        label: Text(l10n.journalAdd),
      ),
      body: entries.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<JournalEntry> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.menu_book_outlined,
              title: l10n.journalEmpty,
              body: l10n.journalEmptyBody,
            );
          }
          return ListView.separated(
            padding: AppSpacing.screen,
            itemCount: list.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (BuildContext context, int i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(l10n.journalSubtitle,
                      style: theme.textTheme.bodySmall),
                );
              }
              final JournalEntry entry = list[i - 1];
              return _EntryCard(
                entry: entry,
                onTap: () => _write(context, ref, existing: entry),
                onDelete: () => _delete(context, ref, entry),
              );
            },
          );
        },
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.onTap,
    required this.onDelete,
  });

  final JournalEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  String _date(AppL10n l10n) {
    final DateTime now = DateTime.now();
    final DateTime d = entry.createdAt;
    final bool sameDay =
        d.year == now.year && d.month == now.month && d.day == now.day;
    if (sameDay) return l10n.commonToday;
    final DateTime yesterday = now.subtract(const Duration(days: 1));
    if (d.year == yesterday.year &&
        d.month == yesterday.month &&
        d.day == yesterday.day) {
      return l10n.commonYesterday;
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return SectionCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(_date(l10n), style: theme.textTheme.labelMedium),
              const Spacer(),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 20),
                tooltip: l10n.journalDelete,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          Text(entry.preview, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _WriteSheet extends StatefulWidget {
  const _WriteSheet({this.initial});

  final String? initial;

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  late final TextEditingController _text =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _text,
            autofocus: true,
            maxLines: 6,
            minLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l10n.journalHint),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => Navigator.pop(context, _text.text),
            child: Text(l10n.journalSave),
          ),
        ],
      ),
    );
  }
}
