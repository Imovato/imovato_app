import 'auth_session.dart';

abstract interface class AuthStorage {
  Future<void> saveToken(String token);
  Future<String?> getToken();
  Future<void> saveUserData({String? email, String? name, String? userId});
  Future<String?> getUserEmail();
  Future<String?> getUserName();
  Future<String?> getUserId();
  Future<void> clearAuthData();
}

abstract interface class AuthRepository {
  Future<AuthSession> signIn({required String email, required String password});

  Future<void> signUp({
    String? id,
    required String userName,
    required String password,
    required String cpf,
    required String email,
    required String name,
    required String type,
  });

  Future<AuthSession?> restoreSession();
  Future<String?> getToken();
  Future<void> logout();
}
