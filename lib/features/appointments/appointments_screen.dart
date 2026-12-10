import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/appointment.dart';
import '../../l10n/generated/app_localizations.dart';
import 'appointment_providers.dart';
import 'appointment_visuals.dart';

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final AsyncValue<List<Appointment>> appts =
        ref.watch(myAppointmentsProvider);
    final AsyncValue<List<AppUser>> counsellors =
        ref.watch(counsellorsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.apptTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.bookAppointment),
        icon: const Icon(Icons.add),
        label: Text(l10n.apptBook),
      ),
      body: appts.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<Appointment> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.event_available_outlined,
              title: l10n.apptNone,
              body: l10n.apptNoneBody,
            );
          }

          final List<Appointment> upcoming =
              list.where((Appointment a) => a.isUpcoming).toList();
          final List<Appointment> past =
              list.where((Appointment a) => !a.isUpcoming).toList();

          final Map<String, String> names = <String, String>{
            for (final AppUser c in counsellors.valueOrNull ?? <AppUser>[])
              c.id: c.name,
          };

          return PageBody(
            children: <Widget>[
              if (upcoming.isNotEmpty) ...<Widget>[
                SectionHeader(title: l10n.apptUpcoming),
                ...upcoming.map((Appointment a) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _AppointmentCard(
                        appointment: a,
                        counsellorName: names[a.counsellorId],
                      ),
                    )),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (past.isNotEmpty) ...<Widget>[
                SectionHeader(title: l10n.apptPast),
                ...past.map((Appointment a) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _AppointmentCard(
                        appointment: a,
                        counsellorName: names[a.counsellorId],
                      ),
                    )),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AppointmentCard extends ConsumerWidget {
  const _AppointmentCard({required this.appointment, this.counsellorName});

  final Appointment appointment;
  final String? counsellorName;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final AppL10n l10n = AppL10n.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.apptCancelConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonConfirm),
          ),
        ],
      ),
    );

    if (ok != true) return;
    await ref
        .read(appointmentRepositoryProvider)
        .updateStatus(appointment.id, AppointmentStatus.cancelled);
    ref.read(dataRevisionProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  formatSlot(appointment.scheduledAt),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              StatusChip(status: appointment.status),
            ],
          ),
          if (counsellorName != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: <Widget>[
                Icon(Icons.person_outline,
                    size: 15, color: theme.colorScheme.outline),
                const SizedBox(width: AppSpacing.xs),
                Text(counsellorName!, style: theme.textTheme.bodySmall),
              ],
            ),
          ],
          if (appointment.reason != null &&
              appointment.reason!.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(appointment.reason!, style: theme.textTheme.bodyMedium),
          ],
          if (appointment.counsellorNote != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Text(appointment.counsellorNote!,
                  style: theme.textTheme.bodySmall),
            ),
          ],
          if (appointment.isUpcoming) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => _cancel(context, ref),
                child: Text(l10n.commonCancel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
