import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../presentation/controllers/login_controller.dart';
import '../presentation/controllers/register_controller.dart';

/// Application configuration supplied by the composition root.
final demoModeProvider = Provider<bool>((ref) => false);

/// App-scoped login controller shared with legacy Provider consumers while the
/// rest of the application is migrated incrementally.
final loginControllerProvider = ChangeNotifierProvider<LoginController>((ref) {
  return LoginController(demoMode: ref.watch(demoModeProvider));
});

/// App-scoped registration controller owned by Riverpod.
final registerControllerProvider =
    ChangeNotifierProvider<RegisterController>((ref) {
  return RegisterController();
});
