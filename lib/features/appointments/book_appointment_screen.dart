import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/appointment.dart';
import '../../l10n/generated/app_localizations.dart';
import 'appointment_providers.dart';
import 'appointment_visuals.dart';

class BookAppointmentScreen extends ConsumerStatefulWidget {
  const BookAppointmentScreen({super.key});

  @override
  ConsumerState<BookAppointmentScreen> createState() =>
      _BookAppointmentScreenState();
}

class _BookAppointmentScreenState
    extends ConsumerState<BookAppointmentScreen> {
  static const Uuid _uuid = Uuid();

  final TextEditingController _reason = TextEditingController();
  AppUser? _counsellor;
  DateTime? _slot;
  bool _shareMood = false;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  List<DateTime> _slots() {
    final DateTime now = DateTime.now();
    final List<DateTime> out = <DateTime>[];

    for (int day = 1; day <= 14 && out.length < 40; day++) {
      final DateTime d = now.add(Duration(days: day));
      if (d.weekday == DateTime.friday || d.weekday == DateTime.saturday) {
        continue;
      }
      for (int hour = 9; hour <= 15; hour++) {
        out.add(DateTime(d.year, d.month, d.day, hour));
      }
    }
    return out;
  }

  Future<void> _book() async {
    final AppUser? user = ref.read(currentUserProvider);
    final AppUser? counsellor = _counsellor;
    final DateTime? slot = _slot;
    if (user == null || counsellor == null || slot == null) return;

    setState(() => _busy = true);

    await ref.read(appointmentRepositoryProvider).book(
          Appointment(
            id: _uuid.v4(),
            studentId: user.id,
            counsellorId: counsellor.id,
            scheduledAt: slot,
            status: AppointmentStatus.pending,
            createdAt: DateTime.now(),
            reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
          ),
        );

    await ref.read(appointmentRepositoryProvider).setShare(
          studentId: user.id,
          counsellorId: counsellor.id,
          active: _shareMood,
        );

    ref.read(dataRevisionProvider.notifier).state++;

    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppL10n.of(context).apptBooked)),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppL10n l10n = AppL10n.of(context);
    final ThemeData theme = Theme.of(context);
    final AsyncValue<List<AppUser>> counsellors =
        ref.watch(counsellorsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.apptBook)),
      body: counsellors.when(
        loading: () => const LoadingView(),
        error: (Object e, _) => ErrorView(message: l10n.commonSomethingWrong),
        data: (List<AppUser> list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.psychology_outlined,
              title: l10n.apptChooseCounsellor,
              body: l10n.counsellorNoStudents,
            );
          }

          final List<DateTime> slots = _slots();

          return Column(
            children: <Widget>[
              Expanded(
                child: ListView(
                  padding: AppSpacing.screen,
                  children: <Widget>[
                    SectionHeader(title: l10n.apptChooseCounsellor),
                    ...list.map((AppUser c) => Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: SectionCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            onTap: () => setState(() => _counsellor = c),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  _counsellor?.id == c.id
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: _counsellor?.id == c.id
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outline,
                                  size: 21,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(c.name,
                                          style:
                                              theme.textTheme.titleMedium),
                                      if (c.specialization != null)
                                        Text(c.specialization!,
                                            style:
                                                theme.textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )),

                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(title: l10n.apptChooseTime),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: slots
                          .take(24)
                          .map((DateTime s) => ChoiceChip(
                                label: Text(formatSlot(s)),
                                selected: _slot == s,
                                onSelected: (_) => setState(() => _slot = s),
                              ))
                          .toList(),
                    ),

                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(title: l10n.apptReason),
                    TextField(
                      controller: _reason,
                      maxLines: 3,
                      maxLength: 300,
                      decoration:
                          InputDecoration(hintText: l10n.apptReasonHint),
                    ),

                    const SizedBox(height: AppSpacing.lg),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _shareMood,
                            onChanged: (bool v) =>
                                setState(() => _shareMood = v),
                            title: Text(l10n.apptShareMood,
                                style: theme.textTheme.titleMedium),
                          ),
                          Text(l10n.apptShareMoodBody,
                              style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: FilledButton(
                  onPressed:
                      (_counsellor == null || _slot == null || _busy)
                          ? null
                          : _book,
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Text(l10n.apptBook),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
