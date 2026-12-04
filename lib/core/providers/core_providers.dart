import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../logging/app_logger.dart';
import '../network/api_client.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => const AppConfig.fromEnvironment(),
);

final appLoggerProvider = Provider<AppLogger>(
  (ref) => const DeveloperLogger(),
);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    config: ref.watch(appConfigProvider),
    httpClient: ref.watch(httpClientProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final transactionApiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  return ApiClient(
    config: AppConfig(
      apiBaseUrl: config.transactionBaseUrl,
      transactionBaseUrl: config.transactionBaseUrl,
      demoMode: config.demoMode,
      environment: config.environment,
    ),
    httpClient: ref.watch(httpClientProvider),
    logger: ref.watch(appLoggerProvider),
  );
});
