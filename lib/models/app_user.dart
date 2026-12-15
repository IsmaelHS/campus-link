enum UserRole { student, delegate, teacher }

UserRole roleFromString(String? v) => UserRole.values.firstWhere(
  (r) => r.name == v,
  orElse: () => UserRole.student,
);

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String classe; // ex. "M2 OIGL"
  final UserRole role;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.classe,
    required this.role,
  });

  bool get canManageResources =>
      role == UserRole.delegate || role == UserRole.teacher;

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'classe': classe,
    'role': role.name,
  };

  factory AppUser.fromMap(String uid, Map<String, dynamic> m) => AppUser(
    uid: uid,
    name: m['name'] ?? '',
    email: m['email'] ?? '',
    classe: m['classe'] ?? '',
    role: roleFromString(m['role'] as String?),
  );
}
