enum UserRole {
  student,
  counsellor,
  admin;

  static UserRole fromName(String value) => UserRole.values.firstWhere(
        (UserRole r) => r.name == value,
        orElse: () => UserRole.student,
      );
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
    this.isActive = true,
    this.specialization,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final DateTime createdAt;
  final bool isActive;

  final String? specialization;

  bool get isStudent => role == UserRole.student;
  bool get isCounsellor => role == UserRole.counsellor;
  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({String? name, bool? isActive, String? specialization}) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email,
      role: role,
      createdAt: createdAt,
      isActive: isActive ?? this.isActive,
      specialization: specialization ?? this.specialization,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'created_at': createdAt.toIso8601String(),
        'is_active': isActive ? 1 : 0,
        'specialization': specialization,
      };

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id']! as String,
        name: map['name']! as String,
        email: map['email']! as String,
        role: UserRole.fromName(map['role']! as String),
        createdAt: DateTime.parse(map['created_at']! as String),
        isActive: (map['is_active'] as int? ?? 1) == 1,
        specialization: map['specialization'] as String?,
      );
}
