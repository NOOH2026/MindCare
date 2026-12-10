import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/mind_game.dart';
import '../../domain/services/mind_game_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'game_record.dart';

class GroundingGameScreen extends ConsumerStatefulWidget {
  const GroundingGameScreen({super.key});

  @override
  ConsumerState<GroundingGameScreen> createState() =>
      _GroundingGameScreenState();
}

class _GroundingGameScreenState extends ConsumerState<GroundingGameScreen> {
  int _step = 0;
  DateTime _startedAt = DateTime.now();

  static const List<IconData> _icons = <IconData>[
    Icons.visibility_outlined,
    Icons.back_hand_outlined,
    Icons.hearing_outlined,
    Icons.air_outlined,
    Icons.restaurant_outlined,
  ];

  bool get _done => _step >= MindGameService.groundingCounts.length;

  void _next() {
    setState(() => _step++);
    if (_done) {
      saveGameRun(
        ref,
        kind: MindGameKind.grounding,
        startedAt: _startedAt,
        score: MindGameService.groundingTotal,
        total: MindGameService.groundingTotal,
      );
    }
  }

  void _restart() {
    setState(() {
      _step = 0;
      _startedAt = DateTime.now();
    });
  }

  List<String> _prompts(AppL10n l10n) => <String>[
        l10n.gamesGroundSee,
        l10n.gamesGroundTouch,
        l10n.gamesGroundHear,
        l10n.gamesGroundSmell,
        l10n.gamesGroundTaste,
      ];

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final List<int> counts = MindGameService.groundingCounts;

    if (_done) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.gamesGroundingTitle)),
        body: SafeArea(
          child: PageBody(
            children: <Widget>[
              const SizedBox(height: AppSpacing.xxl),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.spa_outlined,
                      size: 40, color: theme.colorScheme.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.gamesGroundDone,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.xxl),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _restart,
                child: Text(l10n.gamesPlayAgain),
              ),
              const SizedBox(height: AppSpacing.lg),
              DisclaimerNote(
                text: l10n.gamesNoScoreNote,
                icon: Icons.lock_outline,
              ),
            ],
          ),
        ),
      );
    }

    final int count = counts[_step];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gamesGroundingTitle)),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: LinearProgressIndicator(
                value: (_step + 1) / counts.length,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      decoration: BoxDecoration(
                        color:
                            theme.colorScheme.primary.withValues(alpha: 0.10),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(_icons[_step],
                          size: 36, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      '$count',
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _prompts(l10n)[_step],
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _next,
                child: Text(_step + 1 >= counts.length
                    ? l10n.gamesFinish
                    : l10n.gamesGroundNext),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
