class BackendException implements Exception {
  final int statusCode;
  final String errorCode;
  final String message;

  const BackendException({
    required this.statusCode,
    required this.errorCode,
    required this.message,
  });

  @override
  String toString() => 'BackendException($statusCode, $errorCode): $message';
}

class ConfigurationException extends BackendException {
  const ConfigurationException(String message)
    : super(
        statusCode: 500,
        errorCode: 'CONFIGURATION_ERROR',
        message: message,
      );
}

class AuthenticationException extends BackendException {
  const AuthenticationException([
    String message = 'Autentikasi diperlukan atau sesi tidak valid.',
  ]) : super(statusCode: 401, errorCode: 'UNAUTHORIZED', message: message);
}

class AuthorizationException extends BackendException {
  const AuthorizationException([
    String message = 'Anda tidak memiliki izin untuk mengakses resource ini.',
  ]) : super(statusCode: 403, errorCode: 'FORBIDDEN', message: message);
}

class ValidationException extends BackendException {
  const ValidationException(
    String message, {
    super.errorCode = 'VALIDATION_ERROR',
    super.statusCode = 400,
  }) : super(message: message);
}

class PayloadTooLargeException extends BackendException {
  const PayloadTooLargeException([
    String message =
        'Ukuran payload request melebihi batas maksimum yang diizinkan.',
  ]) : super(
         statusCode: 413,
         errorCode: 'PAYLOAD_TOO_LARGE',
         message: message,
       );
}

class RateLimitException extends BackendException {
  final int retryAfterSeconds;

  const RateLimitException({
    super.message =
        'Terlalu banyak permintaan. Silakan tunggu beberapa saat sebelum mencoba lagi.',
    this.retryAfterSeconds = 60,
  }) : super(statusCode: 429, errorCode: 'RATE_LIMITED');
}

class UpstreamServiceException extends BackendException {
  const UpstreamServiceException([
    String message = 'Layanan upstream sedang mengalami gangguan sementara.',
    int statusCode = 502,
  ]) : super(
         statusCode: statusCode,
         errorCode: 'UPSTREAM_ERROR',
         message: message,
       );
}
