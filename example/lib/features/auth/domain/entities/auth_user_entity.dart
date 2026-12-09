import 'package:equatable/equatable.dart';

class AuthUserEntity extends Equatable {
  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final bool isEmailVerified;
  final DateTime createdAt;

  const AuthUserEntity({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
    this.isEmailVerified = false,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    email,
    name,
    avatarUrl,
    isEmailVerified,
    createdAt,
  ];
}
