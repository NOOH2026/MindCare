import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/mind_game.dart';
import '../../domain/services/mind_game_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'game_record.dart';

class SequenceGameScreen extends ConsumerStatefulWidget {
  const SequenceGameScreen({super.key, this.seed});

  final int? seed;

  static const List<Color> palette = <Color>[
    Color(0xFFC0392B),
    Color(0xFF2E6FA8),
    Color(0xFF2E8B57),
    Color(0xFFC9A227),
  ];

  @override
  ConsumerState<SequenceGameScreen> createState() =>
      _SequenceGameScreenState();
}

class _SequenceGameScreenState extends ConsumerState<SequenceGameScreen> {
  late final MindGameService _service =
      MindGameService(random: widget.seed == null ? null : Random(widget.seed));

  int _round = 1;
  List<int> _sequence = const <int>[];
  List<int> _taps = const <int>[];

  int? _lit;

  bool _playing = false;
  bool _finished = false;
  bool _retrying = false;
  int _cleared = 0;
  DateTime _startedAt = DateTime.now();

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startRound());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _step =>
      AppMotion.reduced(context) ? const Duration(milliseconds: 240) : const Duration(milliseconds: 520);

  void _startRound() {
    if (!mounted) return;
    setState(() {
      _sequence = _service.buildSequence(_round);
      _taps = const <int>[];
      _playing = true;
      _lit = null;
    });
    _playFrom(0);
  }

  void _playFrom(int i) {
    _timer?.cancel();
    if (!mounted) return;

    if (i >= _sequence.length) {
      setState(() {
        _lit = null;
        _playing = false;
        _retrying = false;
      });
      return;
    }

    setState(() => _lit = _sequence[i]);
    _timer = Timer(_step, () {
      if (!mounted) return;
      setState(() => _lit = null);
      _timer = Timer(_step ~/ 3, () => _playFrom(i + 1));
    });
  }

  void _tap(int tile) {
    if (_playing || _finished) return;

    final List<int> taps = <int>[..._taps, tile];

    if (!_service.sequenceStillCorrect(_sequence, taps)) {
      setState(() {
        _taps = const <int>[];
        _retrying = true;
      });
      _timer = Timer(_step, _startRoundReplay);
      return;
    }

    setState(() => _taps = taps);

    if (taps.length < _sequence.length) return;

    _cleared++;
    if (_round >= MindGameService.sequenceRounds) {
      setState(() => _finished = true);
      saveGameRun(
        ref,
        kind: MindGameKind.sequence,
        startedAt: _startedAt,
        score: _cleared,
        total: MindGameService.sequenceRounds,
      );
      return;
    }
    _round++;
    _timer = Timer(_step, _startRound);
  }

  void _startRoundReplay() {
    if (!mounted) return;
    setState(() => _playing = true);
    _playFrom(0);
  }

  void _restart() {
    _timer?.cancel();
    setState(() {
      _round = 1;
      _cleared = 0;
      _finished = false;
      _retrying = false;
      _startedAt = DateTime.now();
    });
    _startRound();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gamesSequenceTitle)),
      body: PageBody(
        children: <Widget>[
          Text(
            l10n.gamesSequenceRound(_round, MindGameService.sequenceRounds),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _finished
                ? l10n.gamesSequenceTitle
                : _retrying
                    ? l10n.gamesSequenceAgain
                    : _playing
                        ? l10n.gamesSequenceWatch
                        : l10n.gamesSequenceYourTurn,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xl),

          if (_finished)
            SectionCard(
              child: Column(
                children: <Widget>[
                  Icon(Icons.check_circle_outline,
                      size: 40, color: theme.colorScheme.primary),
                  const SizedBox(height: AppSpacing.md),
                  Text('$_cleared / ${MindGameService.sequenceRounds}',
                      style: theme.textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: _restart,
                    child: Text(l10n.gamesStart),
                  ),
                ],
              ),
            )
          else
            _Board(
              lit: _lit,
              enabled: !_playing,
              onTap: _tap,
            ),

          const SizedBox(height: AppSpacing.xl),
          DisclaimerNote(
            text: l10n.gamesNoScoreNote,
            icon: Icons.lock_outline,
          ),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.lit, required this.enabled, required this.onTap});

  final int? lit;
  final bool enabled;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      children: <Widget>[
        for (int i = 0; i < SequenceGameScreen.palette.length; i++)
          _Tile(
            colour: SequenceGameScreen.palette[i],
            lit: lit == i,
            onTap: enabled ? () => onTap(i) : null,
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.colour, required this.lit, this.onTap});

  final Color colour;
  final bool lit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          decoration: BoxDecoration(
            color: colour.withValues(alpha: lit ? 1.0 : 0.28),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
        ),
      ),
    );
  }
}
