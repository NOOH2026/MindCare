import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/mind_game.dart';
import '../../domain/services/mind_game_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'game_record.dart';

class MemoryGameScreen extends ConsumerStatefulWidget {
  const MemoryGameScreen({super.key});

  static const List<IconData> symbols = <IconData>[
    Icons.wb_sunny_outlined,
    Icons.cloud_outlined,
    Icons.local_florist_outlined,
    Icons.water_drop_outlined,
    Icons.nightlight_outlined,
    Icons.eco_outlined,
  ];

  @override
  ConsumerState<MemoryGameScreen> createState() => _MemoryGameScreenState();
}

class _MemoryGameScreenState extends ConsumerState<MemoryGameScreen> {
  static const MindGameService _service = MindGameService();

  late List<int> _board = _service.buildMemoryBoard();
  final Set<int> _matched = <int>{};
  int? _first;
  int? _second;
  int _moves = 0;
  bool _locked = false;
  Timer? _flipBack;
  DateTime _startedAt = DateTime.now();

  @override
  void dispose() {
    _flipBack?.cancel();
    super.dispose();
  }

  bool get _isComplete => _matched.length == _board.length;

  void _tap(int index) {
    if (_locked || _matched.contains(index) || index == _first) return;

    setState(() {
      if (_first == null) {
        _first = index;
        return;
      }
      _second = index;
      _moves++;
    });

    if (_service.isMatch(_board, _first!, _second!)) {
      setState(() {
        _matched..add(_first!)..add(_second!);
        _first = null;
        _second = null;
      });
      if (_isComplete) {
        saveGameRun(
          ref,
          kind: MindGameKind.memoryMatch,
          startedAt: _startedAt,
          score: MindGameService.memoryPairs,
          total: MindGameService.memoryPairs,
        );
      }
      return;
    }

    _locked = true;
    _flipBack = Timer(
      AppMotion.reduced(context)
          ? const Duration(milliseconds: 900)
          : const Duration(milliseconds: 700),
      () {
        if (!mounted) return;
        setState(() {
          _first = null;
          _second = null;
          _locked = false;
        });
      },
    );
  }

  void _restart() {
    _flipBack?.cancel();
    setState(() {
      _board = _service.buildMemoryBoard();
      _matched.clear();
      _first = null;
      _second = null;
      _moves = 0;
      _locked = false;
      _startedAt = DateTime.now();
    });
  }

  bool _isFaceUp(int i) =>
      _matched.contains(i) || i == _first || i == _second;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gamesMemoryTitle)),
      body: SafeArea(
        child: _isComplete
            ? _MemoryResult(moves: _moves, onAgain: _restart)
            : Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: <Widget>[
                        _Stat(
                          label: l10n.gamesPairs,
                          value: '${_matched.length ~/ 2}'
                              ' / ${MindGameService.memoryPairs}',
                        ),
                        _Stat(label: l10n.gamesMoves, value: '$_moves'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                        ),
                        itemCount: _board.length,
                        itemBuilder: (BuildContext context, int i) => _Card(
                          symbol: MemoryGameScreen.symbols[_board[i]],
                          faceUp: _isFaceUp(i),
                          matched: _matched.contains(i),
                          onTap: () => _tap(i),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DisclaimerNote(
                      text: l10n.gamesNoScoreNote,
                      icon: Icons.lock_outline,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.symbol,
    required this.faceUp,
    required this.matched,
    required this.onTap,
  });

  final IconData symbol;
  final bool faceUp;
  final bool matched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color face = matched
        ? theme.colorScheme.primary.withValues(alpha: 0.18)
        : theme.colorScheme.surface;

    return Semantics(
      button: !faceUp,
      child: InkWell(
        onTap: faceUp ? null : onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: AppMotion.of(context, const Duration(milliseconds: 180)),
          decoration: BoxDecoration(
            color: faceUp ? face : theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.6),
            ),
          ),
          child: Center(
            child: faceUp
                ? Icon(symbol, size: 32, color: theme.colorScheme.primary)
                : Icon(Icons.question_mark_rounded,
                    size: 24, color: theme.colorScheme.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      children: <Widget>[
        Text(value, style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _MemoryResult extends StatelessWidget {
  const _MemoryResult({required this.moves, required this.onAgain});

  final int moves;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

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
            child: Icon(Icons.grid_view_rounded,
                size: 40, color: theme.colorScheme.primary),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(l10n.gamesOutcomeFinished,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center),
        const SizedBox(height: AppSpacing.lg),
        Text('${l10n.gamesMoves}: $moves',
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
