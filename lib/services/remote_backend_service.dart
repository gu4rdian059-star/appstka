import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_env.dart';
import 'supabase_service.dart';

/// Client terpusat untuk berkomunikasi dengan **Remote Dart Backend**
/// pada operasi yang membutuhkan server-side secret (OTP Password Reset,
/// Brevo Transactional Email, Cloudflare Turnstile Verification, & Health Check).
class RemoteBackendService {
  static const Duration _defaultTimeout = Duration(seconds: 10);
  static http.Client _httpClient = http.Client();

  /// Digunakan pada automated widget/unit testing untuk menyuntikkan mock HTTP client
  /// tanpa melakukan panggilan jaringan keluar.
  static void setHttpClientForTesting(http.Client? client) {
    _httpClient = client ?? http.Client();
  }

  /// Membedakan kegagalan jaringan murni (timeout / unreachable) dari HTTP status error (400/401/403/422).
  /// Sesuai Bagian 15 Spesifikasi: Failover hanya boleh terjadi karena gangguan jaringan,
  /// BUKAN karena server mengembalikan 400 Bad Request atau 403 Forbidden.
  static bool isNetworkError(Object error) {
    if (error is TimeoutException || error is http.ClientException) {
      return true;
    }
    final text = error.toString().toLowerCase();
    return text.contains('socketexception') ||
        text.contains('failed to fetch') ||
        text.contains('connection refused') ||
        text.contains('network is unreachable') ||
        text.contains('XMLHttpRequest error'.toLowerCase());
  }

  /// Memeriksa kesehatan Remote Dart Backend / Gateway (`GET /health`).
  /// Melakukan hingga 2 percobaan cepat agar startup lokal tidak false-negative.
  static Future<bool> checkHealth([String? overrideBaseUrl]) async {
    final baseUrl = overrideBaseUrl ?? AppEnv.remoteBackendUrl;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final resp = await _httpClient
            .get(
              Uri.parse('$baseUrl/health'),
              headers: const {'Accept': 'application/json'},
            )
            .timeout(const Duration(milliseconds: 2000));

        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body);
          if (decoded is Map &&
              (decoded['status'] == 'ok' ||
                  decoded['service'] == 'tka-remote-dart-backend' ||
                  decoded['gateway'] == 'TKA Secure API Gateway')) {
            return true;
          }
        }
      } catch (_) {}
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    }
    return false;
  }

  static Map<String, String> _buildHeaders({
    String? idempotencyKey,
    bool includeAuth = false,
  }) {
    String? accessToken;
    if (includeAuth) {
      try {
        if (SupabaseService.isInitialized) {
          accessToken = SupabaseService.client.auth.currentSession?.accessToken;
        }
      } catch (_) {}
    }

    // KEAMANAN: Jangan pernah mengirim header `apikey` Supabase pada endpoint
    // internal Remote Dart Backend (`/api/security/turnstile/verify`,
    // `/api/auth/password-reset/*`, `/brevo/v3/smtp/email`).
    return <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (accessToken != null && accessToken.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
      if (idempotencyKey != null && idempotencyKey.isNotEmpty)
        'X-Idempotency-Key': idempotencyKey,
    };
  }

  /// TAHAP 1 Password Reset: Meminta pengiriman OTP ke Remote Dart Backend.
  static Future<({bool success, int statusCode, String message, String? devOtp})>
      requestPasswordResetOtp(String email) async {
    final uri = Uri.parse(
      '${AppEnv.remoteBackendUrl}/api/auth/password-reset/request',
    );
    try {
      final resp = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({'email': email.trim().toLowerCase()}),
          )
          .timeout(_defaultTimeout);

      final decoded = _tryDecodeMap(resp.body);
      final msg = (decoded['message'] ?? decoded['msg'] ?? '').toString();
      final devOtp = decoded['dev_otp']?.toString();
      final ok =
          resp.statusCode >= 200 &&
          resp.statusCode < 300 &&
          decoded['success'] != false;

      return (
        success: ok,
        statusCode: resp.statusCode,
        message: msg.isNotEmpty
            ? msg
            : (ok
                  ? 'Jika email terdaftar di sistem TKA, kode OTP 6 digit telah dikirimkan ke kotak masuk Anda.'
                  : 'Permintaan reset kata sandi tidak dapat diproses.'),
        devOtp: devOtp,
      );
    } catch (e) {
      return (
        success: false,
        statusCode: 503,
        message:
            'Tidak dapat terhubung ke server keamanan TKA (${AppEnv.remoteBackendUrl}). '
            'Pastikan Remote Dart Backend sedang berjalan.',
        devOtp: null,
      );
    }
  }

  /// TAHAP 2 Password Reset: Memverifikasi kode OTP 6 digit di Remote Dart Backend.
  static Future<({bool valid, String message, String? resetToken})>
      verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    final uri = Uri.parse(
      '${AppEnv.remoteBackendUrl}/api/auth/password-reset/verify-otp',
    );
    try {
      final resp = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'otp': otp.trim(),
            }),
          )
          .timeout(_defaultTimeout);

      final decoded = _tryDecodeMap(resp.body);
      final msg = (decoded['message'] ?? decoded['msg'] ?? '').toString();
      final token =
          (decoded['reset_token'] ?? decoded['resetToken'])?.toString();
      final ok =
          resp.statusCode >= 200 &&
          resp.statusCode < 300 &&
          (decoded['success'] == true || decoded['valid'] == true) &&
          token != null &&
          token.isNotEmpty;

      return (
        valid: ok,
        message: msg.isNotEmpty
            ? msg
            : (ok
                  ? 'Kode OTP terverifikasi. Silakan buat kata sandi baru Anda.'
                  : 'Kode OTP salah atau telah kedaluwarsa.'),
        resetToken: ok ? token : null,
      );
    } catch (e) {
      return (
        valid: false,
        message:
            'Tidak dapat menghubungi server keamanan TKA untuk memverifikasi OTP.',
        resetToken: null,
      );
    }
  }

  /// TAHAP 3 Password Reset: Menyimpan kata sandi baru melalui Remote Dart Backend.
  static Future<({bool success, String message})> confirmPasswordReset({
    required String email,
    required String resetToken,
    required String newPassword,
  }) async {
    final uri = Uri.parse(
      '${AppEnv.remoteBackendUrl}/api/auth/password-reset/confirm',
    );
    try {
      final resp = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'reset_token': resetToken.trim(),
              'new_password': newPassword,
            }),
          )
          .timeout(_defaultTimeout);

      final decoded = _tryDecodeMap(resp.body);
      final msg = (decoded['message'] ?? decoded['msg'] ?? '').toString();
      final ok =
          resp.statusCode >= 200 &&
          resp.statusCode < 300 &&
          decoded['success'] == true;

      return (
        success: ok,
        message: msg.isNotEmpty
            ? msg
            : (ok
                  ? 'Kata sandi Anda berhasil diperbarui.'
                  : 'Gagal memperbarui kata sandi.'),
      );
    } catch (e) {
      return (
        success: false,
        message:
            'Tidak dapat menghubungi server keamanan TKA untuk memperbarui kata sandi.',
      );
    }
  }

  /// Verifikasi token Cloudflare Turnstile melalui Remote Dart Backend (`POST /api/security/turnstile/verify`).
  static Future<({bool verified, String message})> verifyTurnstileToken({
    required String token,
    String? action,
  }) async {
    final uri = Uri.parse(
      '${AppEnv.remoteBackendUrl}/api/security/turnstile/verify',
    );
    final resp = await _httpClient
        .post(
          uri,
          headers: _buildHeaders(),
          body: jsonEncode({
            'token': token,
            if (action != null && action.isNotEmpty) 'action': action,
          }),
        )
        .timeout(const Duration(seconds: 8));

    final decoded = _tryDecodeMap(resp.body);
    final ok =
        resp.statusCode >= 200 &&
        resp.statusCode < 300 &&
        (decoded['verified'] == true || decoded['success'] == true);
    final msg = (decoded['message'] ?? '').toString();
    return (
      verified: ok,
      message: msg.isNotEmpty
          ? msg
          : (ok
                ? 'Verifikasi Cloudflare Turnstile berhasil.'
                : 'Verifikasi Cloudflare Turnstile ditolak oleh server.'),
    );
  }

  /// Mengirim email transaksional melalui Remote Dart Backend (`POST /brevo/v3/smtp/email`).
  /// Client tidak pernah memegang `BREVO_API_KEY`.
  static Future<({bool success, String? messageId, String? error})>
      sendTransactionalEmail({
    required String recipientEmail,
    required String recipientName,
    required String subject,
    required String htmlContent,
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse('${AppEnv.remoteBackendUrl}/brevo/v3/smtp/email');
    try {
      final resp = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(
              idempotencyKey: idempotencyKey,
              includeAuth: true,
            ),
            body: jsonEncode({
              'to': [
                {
                  'email': recipientEmail.trim().toLowerCase(),
                  'name': recipientName.trim(),
                },
              ],
              'subject': subject.trim(),
              'htmlContent': htmlContent,
              if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = _tryDecodeMap(resp.body);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return (
          success: true,
          messageId: decoded['messageId']?.toString(),
          error: null,
        );
      }

      final errMsg =
          (decoded['message'] ?? decoded['error'] ?? 'HTTP ${resp.statusCode}')
              .toString();
      return (success: false, messageId: null, error: errMsg);
    } catch (e) {
      return (
        success: false,
        messageId: null,
        error: 'Remote Dart Backend tidak terjangkau untuk pengiriman email.',
      );
    }
  }

  static Map<String, dynamic> _tryDecodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return const <String, dynamic>{};
  }
}

