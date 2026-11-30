import 'dart:convert';
import 'dart:io';

/// Logger terstruktur yang secara otomatis menyensor seluruh field dan token sensitif
/// (password, OTP, access_token, refresh_token, api_key, secret_key).
class SafeLogger {
  final bool silent;

  const SafeLogger({this.silent = false});

  static final Set<String> _sensitiveKeys = {
    'password',
    'new_password',
    'old_password',
    'otp',
    'reset_token',
    'token',
    'access_token',
    'refresh_token',
    'provider_token',
    'api_key',
    'api-key',
    'apikey',
    'authorization',
    'secret',
    'secret_key',
    'service_role_key',
    'brevo_api_key',
    'turnstile_secret_key',
  };

  static final List<RegExp> _tokenRedactionPatterns = [
    RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
    RegExp(r'sb_secret_[A-Za-z0-9_\-]+'),
    RegExp(r'xkeysib-[A-Za-z0-9\-]+'),
    RegExp(r'eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+'),
  ];

  /// Menyensor string dari keberadaan JWT, Bearer token, atau API key.
  static String redactString(String input) {
    var result = input;
    for (final pattern in _tokenRedactionPatterns) {
      result = result.replaceAll(pattern, '[REDACTED_SECRET]');
    }
    return result;
  }

  /// Menyensor Map/JSON secara rekursif sebelum dicatat ke log.
  static Map<String, dynamic> redactMap(Map<String, dynamic> source) {
    final sanitized = <String, dynamic>{};
    for (final entry in source.entries) {
      final lowerKey = entry.key.toLowerCase().trim();
      if (_sensitiveKeys.contains(lowerKey) ||
          lowerKey.contains('password') ||
          lowerKey.contains('secret') ||
          lowerKey.contains('token') ||
          lowerKey.contains('otp')) {
        sanitized[entry.key] = '[REDACTED]';
      } else if (entry.value is Map<String, dynamic>) {
        sanitized[entry.key] = redactMap(entry.value as Map<String, dynamic>);
      } else if (entry.value is String) {
        sanitized[entry.key] = redactString(entry.value as String);
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  void logRequest({
    required String requestId,
    required String method,
    required String endpoint,
    required int statusCode,
    required int durationMs,
    String? clientIp,
    String? errorCategory,
  }) {
    if (silent) return;
    final entry = <String, dynamic>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'level':
          statusCode >= 500 ? 'ERROR' : (statusCode >= 400 ? 'WARN' : 'INFO'),
      'request_id': requestId,
      'method': method,
      'endpoint': redactString(endpoint),
      'status_code': statusCode,
      'response_time_ms': durationMs,
      if (clientIp != null) 'client_ip': clientIp,
      if (errorCategory != null) 'error_category': errorCategory,
    };
    stdout.writeln(jsonEncode(entry));
  }

  void info(String message, {Map<String, dynamic>? context}) {
    if (silent) return;
    final entry = <String, dynamic>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'level': 'INFO',
      'message': redactString(message),
      if (context != null) 'context': redactMap(context),
    };
    stdout.writeln(jsonEncode(entry));
  }

  void warn(String message, {Map<String, dynamic>? context}) {
    if (silent) return;
    final entry = <String, dynamic>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'level': 'WARN',
      'message': redactString(message),
      if (context != null) 'context': redactMap(context),
    };
    stdout.writeln(jsonEncode(entry));
  }

  void error(
    String message, {
    String? errorCategory,
    Map<String, dynamic>? context,
  }) {
    if (silent) return;
    final entry = <String, dynamic>{
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'level': 'ERROR',
      'message': redactString(message),
      if (errorCategory != null) 'error_category': errorCategory,
      if (context != null) 'context': redactMap(context),
    };
    stderr.writeln(jsonEncode(entry));
  }
}
