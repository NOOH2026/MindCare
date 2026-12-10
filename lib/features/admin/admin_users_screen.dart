import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../l10n/generated/app_localizations.dart';

final FutureProvider<List<AppUser>> adminUsersProvider =
    FutureProvider<List<AppUser>>((Ref ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(adminRepositoryProvider).listUsers();
});

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  String _roleLabel(AppL10n l10n, UserRole role) => switch (role) {
        UserRole.student => l10n.authRoleStudent,
        UserRole.counsellor => l10n.authRoleCounsellor,
        UserRole.admin => l10n.adminTitle,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<AppUser>> users = ref.watch(adminUsersProvider);
    final AppUser? me = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.authSignOut,
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: users.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<AppUser> list) => Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: DisclaimerNote(
                text: l10n.adminNoAccess,
                icon: Icons.lock_outline,
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                itemCount: list.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (BuildContext context, int i) {
                  final AppUser u = list[i];
                  final bool isSelf = u.id == me?.id;

                  return SectionCard(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(u.name,
                                  style: theme.textTheme.titleMedium),
                              const SizedBox(height: AppSpacing.xs),
                              Text(u.email,
                                  style: theme.textTheme.bodySmall),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: <Widget>[
                                  Chip(
                                    label: Text(_roleLabel(l10n, u.role)),
                                    visualDensity: VisualDensity.compact,
                                    labelStyle:
                                        theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Text(
                                    u.isActive
                                        ? l10n.adminActive
                                        : l10n.adminDisabled,
                                    style:
                                        theme.textTheme.bodySmall?.copyWith(
                                      color: u.isActive
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: u.isActive,
                          onChanged: isSelf
                              ? null
                              : (bool v) async {
                                  await ref
                                      .read(adminRepositoryProvider)
                                      .setActive(u.id, v);
                                  ref
                                      .read(dataRevisionProvider.notifier)
                                      .state++;
                                },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
