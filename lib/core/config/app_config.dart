/// Runtime configuration for the application.
///
/// Values can be supplied with `--dart-define`, for example:
/// `--dart-define=IMOVATO_API_BASE_URL=https://api.example.com/cadastral`.
class AppConfig {
  const AppConfig({
    this.apiBaseUrl = _defaultApiBaseUrl,
    this.transactionBaseUrl = _defaultTransactionBaseUrl,
    this.demoMode = false,
    this.environment = 'development',
  });

  const AppConfig.fromEnvironment()
      : apiBaseUrl = const String.fromEnvironment(
          'IMOVATO_API_BASE_URL',
          defaultValue: _defaultApiBaseUrl,
        ),
        transactionBaseUrl = const String.fromEnvironment(
          'IMOVATO_TRANSACTION_BASE_URL',
          defaultValue: _defaultTransactionBaseUrl,
        ),
        demoMode = const bool.fromEnvironment(
          'IMOVATO_DEMO',
          defaultValue: false,
        ),
        environment = const String.fromEnvironment(
          'IMOVATO_ENVIRONMENT',
          defaultValue: 'development',
        );

  static const String _defaultApiBaseUrl =
      'https://cadastral-imovato-35ca7e6548df.herokuapp.com/cadastral';
  static const String _defaultTransactionBaseUrl =
      'https://transacional-imovato-9daff7c83047.herokuapp.com/transacional';

  final String apiBaseUrl;
  final String transactionBaseUrl;
  final bool demoMode;
  final String environment;

  Uri get baseUri {
    return _parseBaseUri(apiBaseUrl, 'IMOVATO_API_BASE_URL');
  }

  Uri get transactionUri {
    return _parseBaseUri(
      transactionBaseUrl,
      'IMOVATO_TRANSACTION_BASE_URL',
    );
  }

  Uri _parseBaseUri(String value, String variableName) {
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      throw StateError('Invalid $variableName: $value');
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw StateError('Unsupported API URL scheme: ${uri.scheme}');
    }
    return uri.toString().endsWith('/') ? uri : Uri.parse('${uri.toString()}/');
  }
}
