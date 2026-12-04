import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../../core/errors/api_exception.dart';
import '../../domain/auth_repository.dart';
import '../../domain/auth_session.dart';

class LoginController extends ChangeNotifier {
  LoginController({
    required AuthRepository authRepository,
    this.demoMode = false,
  }) : _authRepository = authRepository {
    if (demoMode) {
      isLoggedIn = true;
      userEmail = 'demo@imovato.app';
      userName = 'Marina Demo';
      userId = 'demo-user';
      authToken = 'demo-token';
    }
  }

  final bool demoMode;
  final AuthRepository _authRepository;

  bool loading = false;
  bool isLoggedIn = false;
  String? errorMessage;
  String? userEmail;
  String? userName;
  String? authToken;
  String? userId;

  Future<bool> signIn(String email, String password) async {
    loading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final session = await _authRepository.signIn(
        email: email,
        password: password,
      );
      _applySession(session);
      return true;
    } catch (error) {
      errorMessage = _readErrorMessage(error);
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> restoreSession() async {
    final session = await _authRepository.restoreSession();
    if (session == null) return;
    _applySession(session);
    notifyListeners();
  }

  Future<String?> getToken() async {
    return authToken ?? _authRepository.getToken();
  }

  Future<void> logout() async {
    isLoggedIn = false;
    userEmail = null;
    userName = null;
    authToken = null;
    userId = null;
    await _authRepository.logout();
    notifyListeners();
  }

  void _applySession(AuthSession session) {
    authToken = session.token;
    userEmail = session.email;
    userName = session.name;
    userId = session.userId;
    isLoggedIn = true;
  }

  String _readErrorMessage(Object error) {
    if (error is ApiException && error.responseBody != null) {
      try {
        final body = jsonDecode(error.responseBody!);
        if (body is Map && body['message'] != null) {
          return body['message'].toString();
        }
      } catch (_) {
        // Fall back to the typed API message below.
      }
    }
    return error is ApiException ? error.message : 'Erro ao conectar: $error';
  }
}
