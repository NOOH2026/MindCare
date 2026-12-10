import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/mind_game.dart';
import '../../domain/services/mind_game_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'game_record.dart';

class StroopGameScreen extends ConsumerStatefulWidget {
  const StroopGameScreen({super.key, this.seed});

  final int? seed;

  static const List<Color> palette = <Color>[
    Color(0xFFC0392B),
    Color(0xFF2E6FA8),
    Color(0xFF2E8B57),
    Color(0xFFC9A227),
  ];

  static List<String> labels(AppL10n l10n) => <String>[
        l10n.gamesColourRed,
        l10n.gamesColourBlue,
        l10n.gamesColourGreen,
        l10n.gamesColourYellow,
      ];

  @override
  ConsumerState<StroopGameScreen> createState() => _StroopGameScreenState();
}

class _StroopGameScreenState extends ConsumerState<StroopGameScreen> {
  late final MindGameService _service =
      MindGameService(random: widget.seed == null ? null : Random(widget.seed));

  late List<StroopRound> _rounds = _service.buildStroopRun();
  int _index = 0;
  int _correct = 0;
  bool _finished = false;
  DateTime _startedAt = DateTime.now();

  void _answer(int colourIndex) {
    if (_finished) return;
    if (_rounds[_index].isCorrect(colourIndex)) _correct++;

    setState(() {
      if (_index + 1 >= _rounds.length) {
        _finished = true;
      } else {
        _index++;
      }
    });

    if (_finished) {
      saveGameRun(
        ref,
        kind: MindGameKind.stroop,
        startedAt: _startedAt,
        score: _correct,
        total: _rounds.length,
      );
    }
  }

  void _restart() {
    setState(() {
      _rounds = _service.buildStroopRun();
      _index = 0;
      _correct = 0;
      _finished = false;
      _startedAt = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final List<String> labels = StroopGameScreen.labels(l10n);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gamesStroopTitle)),
      body: SafeArea(
        child: _finished
            ? _Result(
                correct: _correct,
                total: _rounds.length,
                onAgain: _restart,
              )
            : Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: <Widget>[
                        Text(
                          l10n.gamesRound(
                            '${_index + 1}',
                            '${_rounds.length}',
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        LinearProgressIndicator(
                          value: (_index + 1) / _rounds.length,
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Center(
                      child: Text(
                        labels[_rounds[_index].wordIndex],
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: StroopGameScreen
                              .palette[_rounds[_index].inkIndex],
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: <Widget>[
                        Text(l10n.gamesTapTheInk,
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center),
                        const SizedBox(height: AppSpacing.lg),
                        for (int row = 0; row < 2; row++) ...<Widget>[
                          Row(
                            children: <Widget>[
                              for (int col = 0; col < 2; col++) ...<Widget>[
                                if (col > 0)
                                  const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: _ColourButton(
                                    label: labels[row * 2 + col],
                                    swatch: StroopGameScreen
                                        .palette[row * 2 + col],
                                    onPressed: () => _answer(row * 2 + col),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (row == 0) const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ColourButton extends StatelessWidget {
  const _ColourButton({
    required this.label,
    required this.swatch,
    required this.onPressed,
  });

  final String label;
  final Color swatch;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        side: BorderSide(color: swatch, width: 2),
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(color: swatch, shape: BoxShape.circle),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.correct,
    required this.total,
    required this.onAgain,
  });

  final int correct;
  final int total;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    const MindGameService service = MindGameService();

    final MindGameOutcome outcome = service.summarise(
      MindGameSession(
        id: '',
        userId: '',
        kind: MindGameKind.stroop,
        startedAt: DateTime.now(),
        durationSeconds: 0,
        score: correct,
        total: total,
      ),
    );

    final String message = switch (outcome) {
      MindGameOutcome.perfect => l10n.gamesOutcomePerfect,
      MindGameOutcome.strong => l10n.gamesOutcomeStrong,
      MindGameOutcome.finished => l10n.gamesOutcomeFinished,
      MindGameOutcome.incomplete => l10n.gamesOutcomeIncomplete,
    };

    return PageBody(
      children: <Widget>[
        const SizedBox(height: AppSpacing.xxl),
        Center(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.palette_outlined,
                size: 40, color: theme.colorScheme.primary),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(message,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.lg),
        Text('${l10n.gamesScore}: $correct / $total',
            style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: onAgain,
          child: Text(l10n.gamesPlayAgain),
        ),
        const SizedBox(height: AppSpacing.lg),
        DisclaimerNote(text: l10n.gamesNoScoreNote, icon: Icons.lock_outline),
      ],
    );
  }
}
