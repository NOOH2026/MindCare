import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/repositories.dart';

final FutureProvider<List<AppUser>> counsellorsProvider =
    FutureProvider<List<AppUser>>((Ref ref) {
  ref.watch(dataRevisionProvider);
  return ref.watch(appointmentRepositoryProvider).listCounsellors();
});

final FutureProvider<List<Appointment>> myAppointmentsProvider =
    FutureProvider<List<Appointment>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null) return const <Appointment>[];

  final AppointmentRepository repo =
      ref.watch(appointmentRepositoryProvider);
  return user.isCounsellor
      ? repo.forCounsellor(user.id)
      : repo.forStudent(user.id);
});

final FutureProvider<List<AppUser>> sharingStudentsProvider =
    FutureProvider<List<AppUser>>((Ref ref) async {
  ref.watch(dataRevisionProvider);
  final AppUser? user = ref.watch(currentUserProvider);
  if (user == null || !user.isCounsellor) return const <AppUser>[];
  return ref
      .watch(appointmentRepositoryProvider)
      .studentsSharingWith(user.id);
});
