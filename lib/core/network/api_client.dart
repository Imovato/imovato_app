import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/api_exception.dart';
import '../logging/app_logger.dart';

class ApiClient {
  ApiClient({
    required AppConfig config,
    required http.Client httpClient,
    required AppLogger logger,
  })  : _config = config,
        _httpClient = httpClient,
        _logger = logger;

  final AppConfig _config;
  final http.Client _httpClient;
  final AppLogger _logger;

  Future<http.Response> get(
    String path, {
    Map<String, String>? headers,
  }) {
    return request('GET', path, headers: headers);
  }

  Future<http.Response> post(
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return request('POST', path, headers: headers, body: body);
  }

  Future<http.Response> put(
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return request('PUT', path, headers: headers, body: body);
  }

  Future<http.Response> delete(
    String path, {
    Map<String, String>? headers,
  }) {
    return request('DELETE', path, headers: headers);
  }

  Future<http.Response> patch(
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return request('PATCH', path, headers: headers, body: body);
  }

  Future<http.Response> request(
    String method,
    String path, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final uri = _resolve(path);
    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      ...?headers,
    };

    try {
      _logger.debug('$method $uri');
      final request = http.Request(method, uri)
        ..headers.addAll(requestHeaders)
        ..body = body?.toString() ?? '';
      final streamedResponse = await _httpClient.send(request);
      final response = _ensureUtf8Json(
        await http.Response.fromStream(streamedResponse),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.http(
          statusCode: response.statusCode,
          responseBody: response.body,
        );
      }
      return response;
    } on ApiException {
      rethrow;
    } catch (error, stackTrace) {
      _logger.error('Request failed: $method $uri',
          error: error, stackTrace: stackTrace);
      throw ApiException.network(error);
    }
  }

  Uri _resolve(String path) {
    final candidate = Uri.parse(path);
    if (candidate.hasScheme && candidate.hasAuthority) {
      return candidate;
    }
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    return _config.baseUri.resolve(normalizedPath);
  }

  /// The API returns UTF-8 JSON without a charset parameter. The `http`
  /// package otherwise falls back to Latin-1, which corrupts Portuguese
  /// characters such as `ã`, `ç`, and `é`.
  http.Response _ensureUtf8Json(http.Response response) {
    final contentType = response.headers['content-type'];
    if (contentType == null ||
        !contentType.toLowerCase().startsWith('application/json') ||
        contentType.toLowerCase().contains('charset=')) {
      return response;
    }

    return http.Response.bytes(
      response.bodyBytes,
      response.statusCode,
      request: response.request,
      headers: {
        ...response.headers,
        'content-type': '$contentType; charset=utf-8',
      },
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }
}
