import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/mind_game.dart';
import '../../l10n/generated/app_localizations.dart';

class GamesListScreen extends StatelessWidget {
  const GamesListScreen({super.key});

  static IconData iconFor(MindGameKind kind) => switch (kind) {
        MindGameKind.memoryMatch => Icons.grid_view_rounded,
        MindGameKind.stroop => Icons.palette_outlined,
        MindGameKind.grounding => Icons.spa_outlined,
        MindGameKind.sequence => Icons.touch_app_outlined,
      };

  static String routeFor(MindGameKind kind) => switch (kind) {
        MindGameKind.memoryMatch => AppRoutes.gameMemory,
        MindGameKind.stroop => AppRoutes.gameStroop,
        MindGameKind.grounding => AppRoutes.gameGrounding,
        MindGameKind.sequence => AppRoutes.gameSequence,
      };

  static String titleOf(AppL10n l10n, MindGameKind kind) => switch (kind) {
        MindGameKind.memoryMatch => l10n.gamesMemoryTitle,
        MindGameKind.stroop => l10n.gamesStroopTitle,
        MindGameKind.grounding => l10n.gamesGroundingTitle,
        MindGameKind.sequence => l10n.gamesSequenceTitle,
      };

  static String bodyOf(AppL10n l10n, MindGameKind kind) => switch (kind) {
        MindGameKind.memoryMatch => l10n.gamesMemoryBody,
        MindGameKind.stroop => l10n.gamesStroopBody,
        MindGameKind.grounding => l10n.gamesGroundingBody,
        MindGameKind.sequence => l10n.gamesSequenceBody,
      };

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.gamesTitle)),
      body: PageBody(
        children: <Widget>[
          Text(l10n.gamesIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.xl),
          for (final MindGameKind kind in MindGameKind.values) ...<Widget>[
            SectionCard(
              onTap: () => context.push(routeFor(kind)),
              child: Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.10),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Icon(iconFor(kind),
                        color: theme.colorScheme.primary),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(titleOf(l10n, kind),
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(bodyOf(l10n, kind),
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.lg),
          DisclaimerNote(
            text: l10n.gamesNoScoreNote,
            icon: Icons.lock_outline,
          ),
        ],
      ),
    );
  }
}
