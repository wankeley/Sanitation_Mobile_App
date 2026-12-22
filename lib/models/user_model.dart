enum UserRole {
  // ignore: constant_identifier_names
  ADMIN,
  // ignore: constant_identifier_names
  OFFICER,
  // ignore: constant_identifier_names
  SUPERVISOR,
}

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.ADMIN:
        return 'Admin';
      case UserRole.SUPERVISOR:
        return 'Supervisor';
      case UserRole.OFFICER:
        return 'Officer';
    }
  }
}

class User {
  final String? id;
  final String fullName;
  final String email;
  final String? password;
  final String? phoneNumber;
  final UserRole role;
  final String? patrolArea;

  User({
    this.id,
    required this.fullName,
    required this.email,
    this.password,
    this.phoneNumber,
    required this.role,
    this.patrolArea,
  });

  User copyWith({
    String? id,
    String? fullName,
    String? email,
    String? password,
    String? phoneNumber,
    UserRole? role,
    String? patrolArea,
  }) {
    return User(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      password: password ?? this.password,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      role: role ?? this.role,
      patrolArea: patrolArea ?? this.patrolArea,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'fullName': fullName,
      'full_name': fullName,
      'email': email,
      if (password != null) 'password': password,
      'phoneNumber': phoneNumber,
      'phone_number': phoneNumber,
      'role': role.name,
      'patrolArea': patrolArea,
      'patrol_area': patrolArea,
    };
  }

  Map<String, dynamic> toSupabaseMap() {
    return {
      if (id != null) 'id': id,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'role': role.name,
      'patrol_area': patrolArea,
    };
  }

  @override
  String toString() {
    return 'User{id: $id, name: $fullName, role: $role}';
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id']?.toString(),
      fullName: map['full_name'] ?? map['fullName'] ?? '',
      email: map['email'] ?? '',
      password: map['password']?.toString(),
      phoneNumber: map['phone_number'] ?? map['phoneNumber'],
      role: UserRole.values.firstWhere(
        (e) => e.name.toUpperCase() == (map['role'] ?? '').toString().toUpperCase(),
        orElse: () => UserRole.OFFICER,
      ),
      patrolArea: map['patrol_area'] ?? map['patrolArea'],
    );
  }
}
