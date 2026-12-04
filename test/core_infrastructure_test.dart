import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:imovato_app/core/config/app_config.dart';
import 'package:imovato_app/core/errors/api_exception.dart';
import 'package:imovato_app/core/logging/app_logger.dart';
import 'package:imovato_app/core/network/api_client.dart';
import 'package:imovato_app/core/providers/core_providers.dart';

void main() {
  group('AppConfig', () {
    test('uses the deployed API endpoints by default', () {
      const config = AppConfig();

      expect(
        config.baseUri,
        Uri.parse(
          'http://34.200.81.3/cadastral/',
        ),
      );
      expect(
        config.transactionUri,
        Uri.parse(
          'http://34.200.81.3/transacional/',
        ),
      );
    });

    test('normalizes the API base URI', () {
      const config = AppConfig(apiBaseUrl: 'https://api.example.com/v1');

      expect(config.baseUri, Uri.parse('https://api.example.com/v1/'));
    });

    test('rejects unsupported API URLs', () {
      const config = AppConfig(apiBaseUrl: 'file:///tmp/api');

      expect(() => config.baseUri, throwsStateError);
    });
  });

  group('ApiClient', () {
    test('resolves relative paths and applies default headers', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response('{}', 200);
      });
      final apiClient = ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com/v1'),
        httpClient: client,
        logger: const NoopLogger(),
      );

      final response = await apiClient.get('/properties');

      expect(response.statusCode, 200);
      expect(request.url, Uri.parse('https://api.example.com/v1/properties'));
      expect(request.headers['accept'], 'application/json');
    });

    test('decodes charset-less JSON as UTF-8', () async {
      final apiClient = ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((_) async {
          return http.Response.bytes(
            utf8.encode('{"city":"São Paulo","state":"São Paulo"}'),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        logger: const NoopLogger(),
      );

      final response = await apiClient.get('/locations');

      expect(response.body, '{"city":"São Paulo","state":"São Paulo"}');
    });

    test('converts HTTP failures into typed exceptions', () async {
      final apiClient = ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((_) async => http.Response('unauthorized', 401)),
        logger: const NoopLogger(),
      );

      expect(
        () => apiClient.get('/session'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.kind, 'kind', ApiFailureKind.http)
              .having((error) => error.statusCode, 'statusCode', 401),
        ),
      );
    });

    test('converts transport failures into network exceptions', () async {
      final apiClient = ApiClient(
        config: const AppConfig(apiBaseUrl: 'https://api.example.com'),
        httpClient: MockClient((_) async {
          throw http.ClientException('offline');
        }),
        logger: const NoopLogger(),
      );

      expect(
        () => apiClient.get('/session'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.kind,
            'kind',
            ApiFailureKind.network,
          ),
        ),
      );
    });

    test('composes dependencies through Riverpod providers', () {
      final container = ProviderContainer(
        overrides: [
          appConfigProvider.overrideWithValue(
            const AppConfig(apiBaseUrl: 'https://api.example.com'),
          ),
          appLoggerProvider.overrideWithValue(const NoopLogger()),
          httpClientProvider.overrideWithValue(MockClient((_) async {
            return http.Response('{}', 200);
          })),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(apiClientProvider), isA<ApiClient>());
    });
  });
}
