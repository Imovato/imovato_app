/// Runtime configuration for the application.
///
/// Values can be supplied with `--dart-define`, for example:
/// `--dart-define=IMOVATO_API_BASE_URL=https://api.example.com/cadastral`.
class AppConfig {
  const AppConfig({
    this.apiBaseUrl = _defaultApiBaseUrl,
    this.demoMode = false,
    this.environment = 'development',
  });

  const AppConfig.fromEnvironment()
      : apiBaseUrl = const String.fromEnvironment(
          'IMOVATO_API_BASE_URL',
          defaultValue: _defaultApiBaseUrl,
        ),
        demoMode = const bool.fromEnvironment(
          'IMOVATO_DEMO',
          defaultValue: false,
        ),
        environment = const String.fromEnvironment(
          'IMOVATO_ENVIRONMENT',
          defaultValue: 'development',
        );

  static const String _defaultApiBaseUrl = 'http://localhost:8080/cadastral';

  final String apiBaseUrl;
  final bool demoMode;
  final String environment;

  Uri get baseUri {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      throw StateError('Invalid IMOVATO_API_BASE_URL: $apiBaseUrl');
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw StateError('Unsupported API URL scheme: ${uri.scheme}');
    }
    return uri.toString().endsWith('/') ? uri : Uri.parse('${uri.toString()}/');
  }
}
