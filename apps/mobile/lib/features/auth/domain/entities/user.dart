import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String id;
  final String name;
  final String username;
  final String? email;
  final String? phone;
  final String role;
  final String status;

  const User({
    required this.id,
    required this.name,
    required this.username,
    this.email,
    this.phone,
    required this.role,
    required this.status,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'role': role,
        'status': status,
      };

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as String,
        name: json['name'] as String,
        username: json['username'] as String,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        role: json['role'] as String,
        status: json['status'] as String,
      );

  @override
  List<Object?> get props => [id, name, username, email, phone, role, status];
}