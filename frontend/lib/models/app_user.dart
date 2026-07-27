import 'user_role.dart';

/// An authenticated user as returned by the backend.
class AppUser {
  final String id;
  final String fullName;
  final String email;
  final UserRole role;

  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'].toString(),
        fullName: json['fullName'] as String? ?? json['full_name'] as String? ?? '',
        email: json['email'] as String? ?? '',
        role: UserRole.fromWire(json['role'] as String? ?? 'patient'),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'email': email,
        'role': role.wireName,
      };

  String get firstName => fullName.trim().split(' ').first;
}
