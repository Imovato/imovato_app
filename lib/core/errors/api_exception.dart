enum ApiFailureKind { network, http, invalidResponse }

class ApiException implements Exception {
  const ApiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.responseBody,
    this.cause,
  });

  factory ApiException.network(Object cause) {
    return ApiException(
      kind: ApiFailureKind.network,
      message: 'The network request could not be completed.',
      cause: cause,
    );
  }

  factory ApiException.http({
    required int statusCode,
    String? responseBody,
  }) {
    return ApiException(
      kind: ApiFailureKind.http,
      statusCode: statusCode,
      responseBody: responseBody,
      message: 'The server returned HTTP $statusCode.',
    );
  }

  final ApiFailureKind kind;
  final String message;
  final int? statusCode;
  final String? responseBody;
  final Object? cause;

  @override
  String toString() {
    final status = statusCode == null ? '' : ' ($statusCode)';
    return 'ApiException$status: $message';
  }
}
