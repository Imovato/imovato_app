import 'dart:developer' as developer;

abstract interface class AppLogger {
  void debug(String message, {Object? error, StackTrace? stackTrace});

  void info(String message, {Object? error, StackTrace? stackTrace});

  void warning(String message, {Object? error, StackTrace? stackTrace});

  void error(String message, {Object? error, StackTrace? stackTrace});
}

class DeveloperLogger implements AppLogger {
  const DeveloperLogger();

  @override
  void debug(String message, {Object? error, StackTrace? stackTrace}) {
    _log(message, 'DEBUG', error: error, stackTrace: stackTrace);
  }

  @override
  void info(String message, {Object? error, StackTrace? stackTrace}) {
    _log(message, 'INFO', error: error, stackTrace: stackTrace);
  }

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) {
    _log(message, 'WARNING', error: error, stackTrace: stackTrace);
  }

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {
    _log(message, 'ERROR', error: error, stackTrace: stackTrace);
  }

  void _log(
    String message,
    String level, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    developer.log(
      message,
      name: 'imovato',
      level: _levelValue(level),
      error: error,
      stackTrace: stackTrace,
    );
  }

  int _levelValue(String level) {
    return switch (level) {
      'ERROR' => 1000,
      'WARNING' => 900,
      'INFO' => 800,
      _ => 500,
    };
  }
}

class NoopLogger implements AppLogger {
  const NoopLogger();

  @override
  void debug(String message, {Object? error, StackTrace? stackTrace}) {}

  @override
  void info(String message, {Object? error, StackTrace? stackTrace}) {}

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) {}

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {}
}
