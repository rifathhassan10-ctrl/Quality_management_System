import 'role.dart';

/// User model matching MongoDB user document from `/api/users` and `/api/auth/me`.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.designation,
    this.dateOfJoining,
    this.loginAccess = 'Email + Google',
    this.hasLoggedIn = true,
    this.isPrimaryAdmin = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String email;
  final QmsRole role;
  final String designation;
  final String? dateOfJoining;
  final String loginAccess;
  final bool hasLoggedIn;
  final bool isPrimaryAdmin;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  RolePermissions get permissions => RolePermissions.forRole(role);

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: QmsRole.fromString(json['role']?.toString()),
      designation: (json['designation'] ?? '').toString(),
      dateOfJoining: (json['dateOfJoining'] ?? json['joinedAt'])
          ?.toString()
          .split('T')
          .first,
      loginAccess: (json['loginAccess'] ?? 'Email + Google').toString(),
      hasLoggedIn: json['hasLoggedIn'] as bool? ??
          (json['lastLoginAt'] != null),
      isPrimaryAdmin: json['isPrimaryAdmin'] as bool? ??
          ((json['email']?.toString().toLowerCase() ==
              'poovendranhari@gmail.com')),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'email': email,
      'role': role.label,
      'designation': designation,
      if (dateOfJoining != null) 'dateOfJoining': dateOfJoining,
      'loginAccess': loginAccess,
      'hasLoggedIn': hasLoggedIn,
      'isPrimaryAdmin': isPrimaryAdmin,
    };
  }

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    QmsRole? role,
    String? designation,
    String? dateOfJoining,
    String? loginAccess,
    bool? hasLoggedIn,
    bool? isPrimaryAdmin,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      designation: designation ?? this.designation,
      dateOfJoining: dateOfJoining ?? this.dateOfJoining,
      loginAccess: loginAccess ?? this.loginAccess,
      hasLoggedIn: hasLoggedIn ?? this.hasLoggedIn,
      isPrimaryAdmin: isPrimaryAdmin ?? this.isPrimaryAdmin,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
