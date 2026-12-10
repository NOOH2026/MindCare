import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/student_life.dart';
import '../../l10n/generated/app_localizations.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  static const Uuid _uuid = Uuid();
  static const List<int> presets = <int>[15, 25, 45, 60];

  final TextEditingController _label = TextEditingController();

  Timer? _ticker;
  int _planned = 25;
  int _elapsed = 0;
  bool _running = false;
  bool _onBreak = false;
  DateTime? _startedAt;

  @override
  void dispose() {
    _ticker?.cancel();
    _label.dispose();
    super.dispose();
  }

  int get _totalSeconds => (_onBreak ? _breakMinutes : _planned) * 60;
  int get _remaining => (_totalSeconds - _elapsed).clamp(0, _totalSeconds);

  int get _breakMinutes => _planned >= 45 ? 10 : 5;

  void _start() {
    setState(() {
      _running = true;
      _elapsed = 0;
      _startedAt = DateTime.now();
    });

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) return;
      setState(() => _elapsed++);
      if (_elapsed >= _totalSeconds) _complete();
    });
  }

  Future<void> _complete() async {
    _ticker?.cancel();

    if (!_onBreak) {
      await _save(completed: true);
      if (!mounted) return;
      setState(() {
        _onBreak = true;
        _elapsed = 0;
        _running = true;
      });
      _ticker = Timer.periodic(const Duration(seconds: 1), (Timer t) {
        if (!mounted) return;
        setState(() => _elapsed++);
        if (_elapsed >= _totalSeconds) _stopAll();
      });
      return;
    }

    _stopAll();
  }

  void _stopAll() {
    _ticker?.cancel();
    if (!mounted) return;
    setState(() {
      _running = false;
      _onBreak = false;
      _elapsed = 0;
    });
  }

  Future<void> _stopEarly() async {
    _ticker?.cancel();
    if (!_onBreak) await _save(completed: false);
    _stopAll();
  }

  Future<void> _save({required bool completed}) async {
    final AppUser? user = ref.read(currentUserProvider);
    if (user == null || _elapsed < 60) return;

    await ref.read(studentLifeRepositoryProvider).saveFocusSession(
          FocusSession(
            id: _uuid.v4(),
            userId: user.id,
            startedAt: _startedAt ?? DateTime.now(),
            plannedMinutes: _planned,
            focusedSeconds: _elapsed,
            completed: completed,
            label: _label.text.trim().isEmpty ? null : _label.text.trim(),
          ),
        );

    if (completed) {
      final Set<DailyHabit> today = await ref
          .read(studentLifeRepositoryProvider)
          .habitsForDay(user.id, DateTime.now());
      if (!today.contains(DailyHabit.focusedOnce)) {
        await ref.read(studentLifeRepositoryProvider).toggleHabit(
              user.id,
              DailyHabit.focusedOnce,
              DateTime.now(),
            );
      }
    }

    ref.read(dataRevisionProvider.notifier).state++;
  }

  String _clock(int seconds) {
    final int m = seconds ~/ 60;
    final int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<FocusSession>> sessions =
        ref.watch(focusSessionsProvider);

    final double progress =
        _totalSeconds == 0 ? 0 : _elapsed / _totalSeconds;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.focusTitle)),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screen,
          children: <Widget>[
            if (!_running) ...<Widget>[
              Text(l10n.focusSubtitle, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.focusWhatOn, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _label,
                maxLength: 60,
                decoration: InputDecoration(
                  hintText: l10n.focusWhatOnHint,
                  prefixIcon: const Icon(Icons.edit_outlined),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.focusHowLong, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                children: presets
                    .map((int m) => ChoiceChip(
                          label: Text(l10n.focusMinutes(m)),
                          selected: _planned == m,
                          onSelected: (_) => setState(() => _planned = m),
                        ))
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],

            _FocusDial(
              progress: progress,
              label: _running
                  ? (_onBreak ? l10n.focusBreakNow : l10n.focusFocusing)
                  : l10n.focusReady,
              time: _running ? _clock(_remaining) : _clock(_planned * 60),
              onBreak: _onBreak,
            ),

            const SizedBox(height: AppSpacing.xxl),

            if (_running) ...<Widget>[
              OutlinedButton.icon(
                onPressed: _stopEarly,
                icon: const Icon(Icons.stop_rounded),
                label: Text(l10n.focusStop),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: Text(
                  _onBreak ? l10n.focusBreakBody : l10n.focusStayBody,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            ] else
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l10n.focusStart),
              ),

            const SizedBox(height: AppSpacing.xxl),

            sessions.maybeWhen(
              data: (List<FocusSession> list) {
                final List<FocusSession> done =
                    list.where((FocusSession s) => s.completed).toList();
                if (done.isEmpty) return const SizedBox.shrink();

                final int weekMinutes = done.fold<int>(
                    0, (int sum, FocusSession s) => sum + s.focusedMinutes);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SectionHeader(title: l10n.focusThisWeek),
                    SectionCard(
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.timer_outlined,
                              color: theme.colorScheme.primary),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Text(
                              l10n.focusWeekSummary(done.length, weekMinutes),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...done.take(5).map((FocusSession s) => Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: SectionCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    s.label ?? l10n.focusUnlabelled,
                                    style: theme.textTheme.bodyMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(l10n.focusMinutes(s.focusedMinutes),
                                    style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                        )),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _FocusDial extends StatelessWidget {
  const _FocusDial({
    required this.progress,
    required this.label,
    required this.time,
    required this.onBreak,
  });

  final double progress;
  final String label;
  final String time;
  final bool onBreak;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color tint =
        onBreak ? theme.colorScheme.tertiary : theme.colorScheme.primary;

    return Center(
      child: SizedBox(
        width: 240,
        height: 240,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            SizedBox(
              width: 240,
              height: 240,
              child: CircularProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
                backgroundColor: tint.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(tint),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  time,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 46,
                    fontWeight: FontWeight.w300,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
