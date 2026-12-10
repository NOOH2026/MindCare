enum AppointmentStatus {
  pending,
  confirmed,
  completed,
  cancelled;

  static AppointmentStatus fromName(String value) =>
      AppointmentStatus.values.firstWhere(
        (AppointmentStatus s) => s.name == value,
        orElse: () => AppointmentStatus.pending,
      );
}

class Appointment {
  const Appointment({
    required this.id,
    required this.studentId,
    required this.counsellorId,
    required this.scheduledAt,
    required this.status,
    required this.createdAt,
    this.reason,
    this.counsellorNote,
  });

  final String id;
  final String studentId;
  final String counsellorId;
  final DateTime scheduledAt;
  final AppointmentStatus status;
  final DateTime createdAt;
  final String? reason;

  final String? counsellorNote;

  bool get isUpcoming =>
      scheduledAt.isAfter(DateTime.now()) &&
      status != AppointmentStatus.cancelled &&
      status != AppointmentStatus.completed;

  Appointment copyWith({AppointmentStatus? status, String? counsellorNote}) =>
      Appointment(
        id: id,
        studentId: studentId,
        counsellorId: counsellorId,
        scheduledAt: scheduledAt,
        status: status ?? this.status,
        createdAt: createdAt,
        reason: reason,
        counsellorNote: counsellorNote ?? this.counsellorNote,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'student_id': studentId,
        'counsellor_id': counsellorId,
        'scheduled_at': scheduledAt.toIso8601String(),
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
        'reason': reason,
        'counsellor_note': counsellorNote,
      };

  factory Appointment.fromMap(Map<String, Object?> map) => Appointment(
        id: map['id']! as String,
        studentId: map['student_id']! as String,
        counsellorId: map['counsellor_id']! as String,
        scheduledAt: DateTime.parse(map['scheduled_at']! as String),
        status: AppointmentStatus.fromName(map['status']! as String),
        createdAt: DateTime.parse(map['created_at']! as String),
        reason: map['reason'] as String?,
        counsellorNote: map['counsellor_note'] as String?,
      );
}

class MoodShare {
  const MoodShare({
    required this.id,
    required this.studentId,
    required this.counsellorId,
    required this.grantedAt,
    required this.active,
    this.revokedAt,
  });

  final String id;
  final String studentId;
  final String counsellorId;
  final DateTime grantedAt;
  final bool active;
  final DateTime? revokedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'student_id': studentId,
        'counsellor_id': counsellorId,
        'granted_at': grantedAt.toIso8601String(),
        'active': active ? 1 : 0,
        'revoked_at': revokedAt?.toIso8601String(),
      };

  factory MoodShare.fromMap(Map<String, Object?> map) => MoodShare(
        id: map['id']! as String,
        studentId: map['student_id']! as String,
        counsellorId: map['counsellor_id']! as String,
        grantedAt: DateTime.parse(map['granted_at']! as String),
        active: (map['active'] as int? ?? 0) == 1,
        revokedAt: map['revoked_at'] == null
            ? null
            : DateTime.parse(map['revoked_at']! as String),
      );
}
