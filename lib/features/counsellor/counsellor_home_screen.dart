import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/appointment.dart';
import '../../l10n/generated/app_localizations.dart';
import '../appointments/appointment_providers.dart';
import '../appointments/appointment_visuals.dart';

class CounsellorHomeScreen extends ConsumerStatefulWidget {
  const CounsellorHomeScreen({super.key});

  @override
  ConsumerState<CounsellorHomeScreen> createState() =>
      _CounsellorHomeScreenState();
}

class _CounsellorHomeScreenState
    extends ConsumerState<CounsellorHomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? l10n.counsellorTitle : l10n.apptTitle),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: l10n.authSignOut,
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: _tab == 0 ? const _StudentsView() : const _AppointmentsView(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (int i) => setState(() => _tab = i),
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            label: l10n.counsellorTitle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_available_outlined),
            label: l10n.counsellorAppointments,
          ),
        ],
      ),
    );
  }
}

class _StudentsView extends ConsumerWidget {
  const _StudentsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<AppUser>> students =
        ref.watch(sharingStudentsProvider);

    return students.when(
      loading: () => const LoadingView(),
      error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
      data: (List<AppUser> list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.groups_outlined,
            title: l10n.counsellorNoStudents,
            body: l10n.apptShareMoodBody,
          );
        }
        return ListView.separated(
          padding: AppSpacing.screen,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (BuildContext context, int i) {
            final AppUser s = list[i];
            return SectionCard(
              onTap: () => context.push('/counsellor/student/${s.id}'),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    backgroundColor:
                        theme.colorScheme.primary.withValues(alpha: 0.14),
                    child: Text(
                      s.name.isEmpty ? '?' : s.name.characters.first,
                      style: TextStyle(color: theme.colorScheme.primary),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(s.name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(l10n.counsellorSharedMood,
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: theme.colorScheme.outline),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _AppointmentsView extends ConsumerWidget {
  const _AppointmentsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<Appointment>> appts =
        ref.watch(myAppointmentsProvider);

    return appts.when(
      loading: () => const LoadingView(),
      error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
      data: (List<Appointment> list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.event_busy_outlined,
            title: l10n.apptNone,
          );
        }
        return ListView.separated(
          padding: AppSpacing.screen,
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (BuildContext context, int i) {
            final Appointment a = list[i];
            return SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(formatSlot(a.scheduledAt),
                            style: theme.textTheme.titleMedium),
                      ),
                      StatusChip(status: a.status),
                    ],
                  ),
                  if (a.reason != null && a.reason!.trim().isNotEmpty) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    Text(a.reason!, style: theme.textTheme.bodyMedium),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      if (a.status == AppointmentStatus.pending)
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(appointmentRepositoryProvider)
                                .updateStatus(
                                    a.id, AppointmentStatus.confirmed);
                            ref.read(dataRevisionProvider.notifier).state++;
                          },
                          child: Text(l10n.counsellorConfirm),
                        ),
                      if (a.status == AppointmentStatus.confirmed)
                        TextButton(
                          onPressed: () async {
                            await ref
                                .read(appointmentRepositoryProvider)
                                .updateStatus(
                                    a.id, AppointmentStatus.completed);
                            ref.read(dataRevisionProvider.notifier).state++;
                          },
                          child: Text(l10n.counsellorComplete),
                        ),
                      TextButton(
                        onPressed: () =>
                            _addNote(context, ref, a),
                        child: Text(l10n.counsellorFeedback),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _addNote(
    BuildContext context,
    WidgetRef ref,
    Appointment a,
  ) async {
    final AppL10n l10n = AppL10n.of(context);
    final TextEditingController note =
        TextEditingController(text: a.counsellorNote ?? '');

    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.counsellorFeedback),
        content: TextField(
          controller: note,
          maxLines: 4,
          maxLength: 400,
          autofocus: true,
          decoration:
              InputDecoration(hintText: l10n.counsellorFeedbackHint),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(note.text.trim()),
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );

    note.dispose();
    if (result == null || result.isEmpty) return;

    await ref.read(appointmentRepositoryProvider).addCounsellorNote(a.id, result);
    ref.read(dataRevisionProvider.notifier).state++;
  }
}
