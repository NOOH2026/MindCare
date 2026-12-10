import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/mood_visuals.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/mood_entry.dart';
import '../../domain/services/safety_service.dart';
import '../../l10n/generated/app_localizations.dart';

class MoodLogScreen extends ConsumerStatefulWidget {
  const MoodLogScreen({super.key});

  @override
  ConsumerState<MoodLogScreen> createState() => _MoodLogScreenState();
}

class _MoodLogScreenState extends ConsumerState<MoodLogScreen> {
  static const Uuid _uuid = Uuid();

  final TextEditingController _note = TextEditingController();
  MoodType? _selected;
  bool _busy = false;
  bool _loaded = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _prefill(MoodEntry? existing) {
    if (_loaded) return;
    _loaded = true;
    if (existing == null) return;
    _selected = existing.mood;
    _note.text = existing.note ?? '';
  }

  Future<void> _save() async {
    final AppUser? user = ref.read(currentUserProvider);
    final MoodType? mood = _selected;
    if (user == null || mood == null) return;

    setState(() => _busy = true);

    final DateTime now = DateTime.now();
    final MoodEntry? existing = ref.read(todayMoodProvider).valueOrNull;
    final String note = _note.text.trim();

    await ref.read(moodRepositoryProvider).upsert(
          MoodEntry(
            id: existing?.id ?? _uuid.v4(),
            userId: user.id,
            mood: mood,
            entryDate: MoodEntry.dayOf(now),
            createdAt: existing?.createdAt ?? now,
            note: note.isEmpty ? null : note,
          ),
        );

    ref.read(dataRevisionProvider.notifier).state++;

    final SafetyAssessment risk =
        ref.read(safetyServiceProvider).assessNote(note);

    if (!mounted) return;
    setState(() => _busy = false);

    if (risk.isCrisis) {
      context.go(AppRoutes.safety);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppL10n.of(context).moodSaved)),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<MoodEntry?> today = ref.watch(todayMoodProvider);

    today.whenData(_prefill);

    return Scaffold(
      appBar: AppBar(
        title: Text(today.value == null ? l10n.moodTitle : l10n.moodEditToday),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: ListView(
                padding: AppSpacing.screen,
                children: <Widget>[
                  Text(l10n.moodHowFeel, style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xl),

                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.md,
                    crossAxisSpacing: AppSpacing.md,
                    childAspectRatio: 1.05,
                    children: MoodType.values
                        .map((MoodType m) => MoodChoice(
                              mood: m,
                              selected: _selected == m,
                              onTap: () => setState(() => _selected = m),
                            ))
                        .toList(),
                  ),

                  const SizedBox(height: AppSpacing.xxl),
                  Text(l10n.moodNoteLabel, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _note,
                    maxLines: 4,
                    maxLength: 500,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: l10n.moodNoteHint,
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),
                  DisclaimerNote(text: l10n.settingsDisclaimerBody),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FilledButton(
                onPressed: (_selected == null || _busy) ? null : _save,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Text(l10n.commonSave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
