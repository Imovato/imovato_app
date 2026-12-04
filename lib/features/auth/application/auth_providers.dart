import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/providers/core_providers.dart';
import '../data/auth_repository_impl.dart';
import '../data/shared_preferences_auth_storage.dart';
import '../domain/auth_repository.dart';
import '../presentation/controllers/login_controller.dart';
import '../presentation/controllers/register_controller.dart';

/// Application configuration supplied by the composition root.
final demoModeProvider = Provider<bool>((ref) => false);

final authStorageProvider = Provider<AuthStorage>(
  (ref) => SharedPreferencesAuthStorage(),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    apiClient: ref.watch(apiClientProvider),
    storage: ref.watch(authStorageProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

/// App-scoped login controller shared with legacy Provider consumers while the
/// rest of the application is migrated incrementally.
final loginControllerProvider = ChangeNotifierProvider<LoginController>((ref) {
  return LoginController(
    authRepository: ref.watch(authRepositoryProvider),
    demoMode: ref.watch(demoModeProvider),
  );
});

/// App-scoped registration controller owned by Riverpod.
final registerControllerProvider =
    ChangeNotifierProvider<RegisterController>((ref) {
  return RegisterController(
    authRepository: ref.watch(authRepositoryProvider),
    logger: ref.watch(appLoggerProvider),
  );
});
