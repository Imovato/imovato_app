class AuthSession {
  const AuthSession({
    required this.token,
    required this.email,
    required this.name,
    required this.userId,
  });

  final String token;
  final String email;
  final String name;
  final String userId;
}
