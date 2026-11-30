import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../core/exceptions.dart';
import '../core/logger.dart';
import '../utils/security_utils.dart';

class TurnstileVerifyResult {
  final bool verified;
  final String message;
  final List<String> errorCodes;

  const TurnstileVerifyResult({
    required this.verified,
    required this.message,
    this.errorCodes = const [],
  });
}

class BackendTurnstileService {
  final AppConfig config;
  final SafeLogger logger;
  final http.Client _httpClient;

  /// Cache token yang sudah pernah diverifikasi untuk mencegah replay attack (TTL 5 menit).
  final Map<String, DateTime> _usedTokenHashes = {};

  BackendTurnstileService({
    required this.config,
    required this.logger,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  static const Duration tokenReplayWindow = Duration(minutes: 5);

  Future<TurnstileVerifyResult> verifyToken({
    required String token,
    String? remoteIp,
    String? expectedAction,
  }) async {
    final cleanToken = token.trim();
    if (cleanToken.isEmpty ||
        cleanToken.length < 10 ||
        cleanToken.length > 2048) {
      return const TurnstileVerifyResult(
        verified: false,
        message:
            'Token verifikasi keamanan (Turnstile) tidak valid atau kosong.',
        errorCodes: ['invalid-input-response'],
      );
    }

    // Tolak dummy token pada environment staging & production
    final isSyntheticDummy =
        cleanToken.contains('.DUMMY.') ||
        cleanToken.startsWith('cf.turnstile.');
    if (!config.isDevelopment && isSyntheticDummy) {
      return const TurnstileVerifyResult(
        verified: false,
        message:
            'Token dummy tidak diizinkan pada environment non-development.',
        errorCodes: ['dummy-token-rejected'],
      );
    }

    // 1. Cek Replay Attack (Token yang sudah pernah diverifikasi tidak boleh dipakai ulang)
    final now = DateTime.now();
    _cleanupReplayCache(now);
    final tokenHash = SecurityUtils.sha256Hex(cleanToken);
    if (_usedTokenHashes.containsKey(tokenHash)) {
      return const TurnstileVerifyResult(
        verified: false,
        message: 'Token keamanan telah digunakan sebelumnya (duplicate token).',
        errorCodes: ['timeout-or-duplicate'],
      );
    }

    // 2. Kirim verifikasi ke Cloudflare Siteverify
    try {
      final uri = Uri.parse(
        'https://challenges.cloudflare.com/turnstile/v0/siteverify',
      );
      final body = <String, String>{
        'secret': config.turnstileSecretKey,
        'response': cleanToken,
        if (remoteIp != null && remoteIp.isNotEmpty) 'remoteip': remoteIp,
      };

      final response = await _httpClient
          .post(uri, body: body)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        logger.warn(
          'Cloudflare Turnstile siteverify mengembalikan HTTP non-200',
          context: {'status_code': response.statusCode},
        );
        throw const UpstreamServiceException(
          'Layanan verifikasi Cloudflare Turnstile tidak merespons dengan benar.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const UpstreamServiceException(
          'Respons Cloudflare Turnstile tidak dapat diproses.',
        );
      }

      final success = decoded['success'] == true;
      final errorCodes =
          (decoded['error-codes'] is List)
              ? (decoded['error-codes'] as List)
                  .map((e) => e.toString())
                  .toList()
              : <String>[];

      if (!success) {
        return TurnstileVerifyResult(
          verified: false,
          message: 'Verifikasi Cloudflare Turnstile gagal.',
          errorCodes: errorCodes,
        );
      }

      // Validasi hostname jika dikonfigurasi di server
      if (config.turnstileExpectedHostname.isNotEmpty) {
        final hostname = decoded['hostname']?.toString().toLowerCase() ?? '';
        if (hostname.isNotEmpty &&
            hostname != config.turnstileExpectedHostname.toLowerCase()) {
          return const TurnstileVerifyResult(
            verified: false,
            message:
                'Hostname token Turnstile tidak sesuai dengan domain resmi.',
            errorCodes: ['hostname-mismatch'],
          );
        }
      }

      // Validasi action jika dikirim dan dikembalikan oleh Cloudflare
      if (expectedAction != null && expectedAction.isNotEmpty) {
        final action = decoded['action']?.toString() ?? '';
        if (action.isNotEmpty && action != expectedAction) {
          return const TurnstileVerifyResult(
            verified: false,
            message: 'Action token Turnstile tidak sesuai.',
            errorCodes: ['action-mismatch'],
          );
        }
      }

      // Tandai token telah digunakan agar tidak bisa di-replay
      _usedTokenHashes[tokenHash] = now;

      return const TurnstileVerifyResult(
        verified: true,
        message: 'Verifikasi Cloudflare Turnstile berhasil.',
      );
    } on BackendException {
      rethrow;
    } catch (e) {
      // Pada development lokal tanpa internet, jika memakai official test secret key,
      // izinkan fallback dev; pada production/staging wajib gagal aman (fail-closed).
      if (config.isDevelopment &&
          config.turnstileSecretKey ==
              AppConfig.cloudflareAlwaysPassTestSecret) {
        _usedTokenHashes[tokenHash] = now;
        return const TurnstileVerifyResult(
          verified: true,
          message:
              'Verifikasi Turnstile berhasil (Development Test Key Fallback).',
        );
      }
      logger.error(
        'Gagal menghubungi Cloudflare Turnstile siteverify',
        errorCategory: 'TURNSTILE_NETWORK_ERROR',
        context: {'error': e.toString()},
      );
      throw const UpstreamServiceException(
        'Gagal memverifikasi token keamanan ke Cloudflare.',
        504,
      );
    }
  }

  void _cleanupReplayCache(DateTime now) {
    _usedTokenHashes.removeWhere(
      (_, usedAt) => now.difference(usedAt) >= tokenReplayWindow,
    );
  }
}
