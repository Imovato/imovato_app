import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:imovato_app/core/config/app_config.dart';
import 'package:imovato_app/core/logging/app_logger.dart';
import 'package:imovato_app/core/network/api_client.dart';
import 'package:imovato_app/features/auth/data/auth_repository_impl.dart';
import 'package:imovato_app/features/auth/domain/auth_repository.dart';

class _MemoryAuthStorage implements AuthStorage {
  String? token;
  String? email;
  String? name;
  String? userId;

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> saveUserData(
      {String? email, String? name, String? userId}) async {
    this.email = email;
    this.name = name;
    this.userId = userId;
  }

  @override
  Future<String?> getUserEmail() async => email;

  @override
  Future<String?> getUserName() async => name;

  @override
  Future<String?> getUserId() async => userId;

  @override
  Future<void> clearAuthData() async {
    token = null;
    email = null;
    name = null;
    userId = null;
  }
}

void main() {
  test('sign in maps and persists a session', () async {
    final storage = _MemoryAuthStorage();
    final repository = AuthRepositoryImpl(
      apiClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((request) async {
          expect(request.url.path, '/auth');
          return http.Response(
            '{"token":"token-123","name":"Marina","userId":"user-1"}',
            200,
          );
        }),
        logger: const NoopLogger(),
      ),
      storage: storage,
      logger: const NoopLogger(),
    );

    final session = await repository.signIn(
      email: 'marina@example.com',
      password: 'secret123',
    );

    expect(session.token, 'token-123');
    expect(session.name, 'Marina');
    expect(session.userId, 'user-1');
    expect(storage.token, 'token-123');
    expect(storage.email, 'marina@example.com');
  });

  test('restores and clears a persisted session', () async {
    final storage = _MemoryAuthStorage()
      ..token = 'token-123'
      ..email = 'marina@example.com'
      ..name = 'Marina'
      ..userId = 'user-1';
    final repository = AuthRepositoryImpl(
      apiClient: ApiClient(
        config: const AppConfig(),
        httpClient: MockClient((_) async => http.Response('{}', 200)),
        logger: const NoopLogger(),
      ),
      storage: storage,
      logger: const NoopLogger(),
    );

    final session = await repository.restoreSession();
    expect(session?.userId, 'user-1');

    await repository.logout();
    expect(await repository.restoreSession(), isNull);
  });

  test('registration uses the auth endpoint boundary', () async {
    final storage = _MemoryAuthStorage();
    final repository = AuthRepositoryImpl(
      apiClient: ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((request) async {
          expect(request.url.path, '/users');
          expect(request.method, 'POST');
          return http.Response('{}', 201);
        }),
        logger: const NoopLogger(),
      ),
      storage: storage,
      logger: const NoopLogger(),
    );

    await expectLater(
      repository.signUp(
        userName: 'marina',
        password: 'secret123',
        cpf: '12345678901',
        email: 'marina@example.com',
        name: 'Marina',
        type: 'ROLE_GUEST',
      ),
      completes,
    );
  });
}
