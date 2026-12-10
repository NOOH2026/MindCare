import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/repositories.dart';
import 'firestore_refs.dart';

class AppointmentRepositoryFirebase implements AppointmentRepository {
  const AppointmentRepositoryFirebase();

  @override
  Future<List<AppUser>> listCounsellors() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await db
        .collection(Collections.users)
        .where('role', isEqualTo: UserRole.counsellor.name)
        .where('is_active', isEqualTo: 1)
        .get();

    final List<AppUser> all = snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            AppUser.fromMap(d.data()))
        .toList();
    all.sort((AppUser a, AppUser b) => a.name.compareTo(b.name));
    return all;
  }

  @override
  Future<List<Appointment>> forStudent(String studentId) =>
      _byParty('student_id', studentId);

  @override
  Future<List<Appointment>> forCounsellor(String counsellorId) =>
      _byParty('counsellor_id', counsellorId);

  @override
  Future<Appointment> book(Appointment appointment) async {
    await db
        .collection(Collections.appointments)
        .doc(appointment.id)
        .set(appointment.toMap());
    return appointment;
  }

  @override
  Future<Appointment> updateStatus(String id, AppointmentStatus status) =>
      _patch(id, <String, Object?>{'status': status.name});

  @override
  Future<Appointment> addCounsellorNote(String id, String note) =>
      _patch(id, <String, Object?>{'counsellor_note': note});

  @override
  Future<List<AppUser>> studentsSharingWith(String counsellorId) async {
    final QuerySnapshot<Map<String, dynamic>> shares = await db
        .collection(Collections.moodShares)
        .where('counsellor_id', isEqualTo: counsellorId)
        .where('active', isEqualTo: 1)
        .get();

    final List<AppUser> students = <AppUser>[];
    for (final QueryDocumentSnapshot<Map<String, dynamic>> share
        in shares.docs) {
      final DocumentSnapshot<Map<String, dynamic>> user = await db
          .collection(Collections.users)
          .doc(share.data()['student_id']! as String)
          .get();
      final Map<String, dynamic>? data = user.data();
      if (data != null) students.add(AppUser.fromMap(data));
    }

    students.sort((AppUser a, AppUser b) => a.name.compareTo(b.name));
    return students;
  }

  @override
  Future<MoodShare?> shareBetween(
    String studentId,
    String counsellorId,
  ) async {
    final DocumentSnapshot<Map<String, dynamic>> doc = await db
        .collection(Collections.moodShares)
        .doc(shareId(studentId, counsellorId))
        .get();
    final Map<String, dynamic>? data = doc.data();
    return data == null ? null : MoodShare.fromMap(data);
  }

  @override
  Future<void> setShare({
    required String studentId,
    required String counsellorId,
    required bool active,
  }) async {
    final String id = shareId(studentId, counsellorId);
    final DateTime now = DateTime.now();

    await db.collection(Collections.moodShares).doc(id).set(<String, Object?>{
      'id': id,
      'student_id': studentId,
      'counsellor_id': counsellorId,
      'active': active ? 1 : 0,
      'granted_at': now.toIso8601String(),
      'revoked_at': active ? null : now.toIso8601String(),
    }, SetOptions(merge: true));
  }

  Future<List<Appointment>> _byParty(String field, String id) async {
    final List<Map<String, Object?>> rows =
        await docsForUser(Collections.appointments, id, field: field);
    sortByDateDesc(rows, 'scheduled_at');
    return rows.map(Appointment.fromMap).toList();
  }

  Future<Appointment> _patch(String id, Map<String, Object?> changes) async {
    final DocumentReference<Map<String, dynamic>> ref =
        db.collection(Collections.appointments).doc(id);
    await ref.update(changes);

    final DocumentSnapshot<Map<String, dynamic>> doc = await ref.get();
    final Map<String, dynamic>? data = doc.data();
    if (data == null) throw AppException('not_found');
    return Appointment.fromMap(data);
  }
}

class AdminRepositoryFirebase implements AdminRepository {
  const AdminRepositoryFirebase();

  @override
  Future<List<AppUser>> listUsers() async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await db.collection(Collections.users).get();

    final List<AppUser> all = snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            AppUser.fromMap(d.data()))
        .toList();
    all.sort((AppUser a, AppUser b) {
      final int byRole = a.role.name.compareTo(b.role.name);
      return byRole != 0 ? byRole : a.name.compareTo(b.name);
    });
    return all;
  }

  @override
  Future<void> setActive(String userId, bool active) async {
    await db
        .collection(Collections.users)
        .doc(userId)
        .update(<String, Object?>{'is_active': active ? 1 : 0});
  }
}
