import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/providers/core_providers.dart';
import 'features/auth/application/auth_providers.dart';
import 'shared/services/auth_storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const appConfig = AppConfig.fromEnvironment();
  if (!appConfig.demoMode) {
    await AuthStorageService().clearAuthData();
  }

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(appConfig),
        demoModeProvider.overrideWithValue(appConfig.demoMode),
      ],
      child: App(demoMode: appConfig.demoMode),
    ),
  );
}
