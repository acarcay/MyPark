class AuthUser {
  final String id;
  final String email;
  final String username;
  final String? position;
  final int? heightCm;
  final Map<String, dynamic>? avatarConfig;
  final DateTime createdAt;

  const AuthUser({
    required this.id,
    required this.email,
    required this.username,
    this.position,
    this.heightCm,
    this.avatarConfig,
    required this.createdAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      email: json['email'] as String,
      username: json['username'] as String,
      position: json['position'] as String?,
      heightCm: json['heightCm'] as int?,
      avatarConfig: json['avatarConfig'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class AuthResult {
  final AuthUser user;
  final String token;

  const AuthResult({
    required this.user,
    required this.token,
  });
}
