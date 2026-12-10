import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/features.dart';
import '../../core/config/app_config.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../l10n/generated/app_localizations.dart';

class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final AppL10n l10n = AppL10n.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.authSignOutConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.authSignOut),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AppUser? user = ref.watch(currentUserProvider);

    if (user == null) return const LoadingView();

    return PageBody(
      children: <Widget>[
        const SizedBox(height: AppSpacing.lg),
        Center(
          child: Column(
            children: <Widget>[
              CircleAvatar(
                radius: 42,
                backgroundColor:
                    theme.colorScheme.primary.withValues(alpha: 0.14),
                child: Text(
                  user.name.isEmpty ? '?' : user.name.characters.first,
                  style: theme.textTheme.displaySmall
                      ?.copyWith(color: theme.colorScheme.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(user.name, style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(user.email, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),

        SectionCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              if (Features.counselling) ...<Widget>[
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: Text(l10n.apptTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.appointments),
                ),
                const Divider(height: 1),
              ],
              if (Features.counselling) ...<Widget>[
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: Text(l10n.contactTitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.contact),
                ),
                const Divider(height: 1),
              ],
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text(l10n.settingsTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.settings),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.lg),
        Center(
          child: SafetyLink(
            label: l10n.safetyNeedHelpNow,
            onTap: () => context.push(AppRoutes.safety),
          ),
        ),

        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () => _signOut(context, ref),
          icon: const Icon(Icons.logout),
          label: Text(l10n.authSignOut),
        ),

        const SizedBox(height: AppSpacing.xl),
        Center(
          child: Text(
            '${AppConfig.appName} ${AppConfig.appVersion}',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
