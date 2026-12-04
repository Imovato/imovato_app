import 'dart:convert';

import 'package:jwt_decoder/jwt_decoder.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_session.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required ApiClient apiClient,
    required AuthStorage storage,
    required AppLogger logger,
  })  : _apiClient = apiClient,
        _storage = storage,
        _logger = logger;

  final ApiClient _apiClient;
  final AuthStorage _storage;
  final AppLogger _logger;

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.post(
      '/auth',
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = _decodeObject(response.body);
    final token = data['token']?.toString();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        kind: ApiFailureKind.invalidResponse,
        message: 'The authentication response did not include a token.',
      );
    }

    final session = AuthSession(
      token: token,
      email: email,
      name: _readName(data, email),
      userId: _readUserId(data, token, email),
    );
    await _storage.saveToken(session.token);
    await _storage.saveUserData(
      email: session.email,
      name: session.name,
      userId: session.userId,
    );
    _logger.info('Authentication succeeded for $email');
    return session;
  }

  @override
  Future<void> signUp({
    String? id,
    required String userName,
    required String password,
    required String cpf,
    required String email,
    required String name,
    required String type,
  }) async {
    final body = <String, dynamic>{
      'userName': userName,
      'password': password,
      'cpf': cpf,
      'email': email,
      'name': name,
      'type': type,
      if (id != null) 'id': id,
    };
    await _apiClient.post('/users', body: jsonEncode(body));
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;

    return AuthSession(
      token: token,
      email: await _storage.getUserEmail() ?? '',
      name: await _storage.getUserName() ?? '',
      userId: await _storage.getUserId() ?? '',
    );
  }

  @override
  Future<String?> getToken() => _storage.getToken();

  @override
  Future<void> logout() => _storage.clearAuthData();

  Map<String, dynamic> _decodeObject(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (error, stackTrace) {
      _logger.error(
        'Invalid authentication response JSON',
        error: error,
        stackTrace: stackTrace,
      );
    }
    throw const ApiException(
      kind: ApiFailureKind.invalidResponse,
      message: 'The server returned an invalid authentication response.',
    );
  }

  String _readName(Map<String, dynamic> data, String email) {
    return data['userName']?.toString() ??
        data['name']?.toString() ??
        data['username']?.toString() ??
        email.split('@').first;
  }

  String _readUserId(Map<String, dynamic> data, String token, String email) {
    final directId = data['userId'] ?? data['id'] ?? data['_id'];
    if (directId != null && directId.toString().isNotEmpty) {
      return directId.toString();
    }
    final nestedUser = data['user'];
    if (nestedUser is Map) {
      final nestedId =
          nestedUser['id'] ?? nestedUser['_id'] ?? nestedUser['userId'];
      if (nestedId != null && nestedId.toString().isNotEmpty) {
        return nestedId.toString();
      }
    }
    try {
      final decoded = JwtDecoder.decode(token);
      final jwtId = decoded['sub'] ??
          decoded['userId'] ??
          decoded['id'] ??
          decoded['user_id'] ??
          decoded['uid'];
      if (jwtId != null && jwtId.toString().isNotEmpty) return jwtId.toString();
    } catch (error, stackTrace) {
      _logger.warning(
        'Could not extract user ID from authentication token',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return email;
  }
}
