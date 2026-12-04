import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/app_config.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/network/api_client.dart';
import '../../data/auth_repository_impl.dart';
import '../../domain/auth_repository.dart';

class RegisterController extends ChangeNotifier {
  RegisterController({
    AuthRepository? authRepository,
    http.Client? client,
    AppLogger? logger,
  })  : _authRepository = authRepository ??
            AuthRepositoryImpl(
              apiClient: ApiClient(
                config: const AppConfig(),
                httpClient: client ?? http.Client(),
                logger: const NoopLogger(),
              ),
              storage: const _NoopAuthStorage(),
              logger: const NoopLogger(),
            ),
        _logger = logger ?? const NoopLogger();

  final AuthRepository _authRepository;
  final AppLogger _logger;
  bool loading = false;

  Future<bool> signUp({
    String? id,
    required String userName,
    required String password,
    required String cpf,
    required String email,
    required String name,
    required String type,
  }) async {
    loading = true;
    notifyListeners();
    try {
      await _authRepository.signUp(
        id: id,
        userName: userName,
        password: password,
        cpf: cpf,
        email: email,
        name: name,
        type: type,
      );
      return true;
    } catch (error) {
      _logger.error('Registration failed', error: error);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

class _NoopAuthStorage implements AuthStorage {
  const _NoopAuthStorage();

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<String?> getToken() async => null;

  @override
  Future<void> saveUserData(
      {String? email, String? name, String? userId}) async {}

  @override
  Future<String?> getUserEmail() async => null;

  @override
  Future<String?> getUserName() async => null;

  @override
  Future<String?> getUserId() async => null;

  @override
  Future<void> clearAuthData() async {}
}
