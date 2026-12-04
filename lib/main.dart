import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'features/auth/application/auth_providers.dart';
import 'shared/services/auth_storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const demoMode = bool.fromEnvironment('IMOVATO_DEMO', defaultValue: false);
  if (!demoMode) {
    await AuthStorageService().clearAuthData();
  }

  runApp(
    ProviderScope(
      overrides: [demoModeProvider.overrideWithValue(demoMode)],
      child: const App(demoMode: demoMode),
    ),
  );
}
