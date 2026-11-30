import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../core/exceptions.dart';
import '../core/logger.dart';
import '../utils/security_utils.dart';
import '../utils/validators.dart';

class BrevoSendResult {
  final bool sent;
  final bool deduplicated;
  final String? messageId;
  final String message;

  const BrevoSendResult({
    required this.sent,
    this.deduplicated = false,
    this.messageId,
    required this.message,
  });
}

class BackendBrevoService {
  final AppConfig config;
  final SafeLogger logger;
  final http.Client _httpClient;

  /// Cache idempotency untuk mencegah pengiriman email ganda dalam jendela 3 menit.
  final Map<String, DateTime> _idempotencyCache = {};

  BackendBrevoService({
    required this.config,
    required this.logger,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  static const Duration idempotencyWindow = Duration(minutes: 3);

  Future<BrevoSendResult> sendTransactionalEmail({
    required String toEmail,
    required String toName,
    required String subject,
    required String htmlContent,
    String? idempotencyKey,
  }) async {
    final cleanEmail = toEmail.trim().toLowerCase();
    if (!Validators.isValidEmail(cleanEmail)) {
      throw const ValidationException(
        'Format alamat email penerima tidak valid.',
      );
    }

    final cleanSubject = subject.trim();
    if (cleanSubject.isEmpty || cleanSubject.length > 180) {
      throw const ValidationException('Subjek email tidak valid.');
    }

    // 1. Cek Idempotency agar email tidak terkirim ganda
    final now = DateTime.now();
    _cleanupIdempotencyCache(now);

    final dedupFingerprint = SecurityUtils.sha256Hex(
      '$cleanEmail|$cleanSubject|${idempotencyKey ?? htmlContent.length}',
    );
    final existingSentAt = _idempotencyCache[dedupFingerprint];
    if (existingSentAt != null &&
        now.difference(existingSentAt) < idempotencyWindow) {
      return const BrevoSendResult(
        sent: true,
        deduplicated: true,
        message: 'Email identik baru saja dikirim (idempotent deduplicated).',
      );
    }

    // 2. Jika pada environment development BREVO_API_KEY belum diisi, kembalikan status simulasi dev yang aman
    if (config.brevoApiKey.isEmpty ||
        config.brevoApiKey == 'your-brevo-api-key' ||
        config.brevoApiKey.startsWith('xkeysib-replace')) {
      if (config.isDevelopment) {
        _idempotencyCache[dedupFingerprint] = now;
        logger.info(
          'Mode development tanpa BREVO_API_KEY aktif: pengiriman email disimulasikan.',
          context: {'recipient': cleanEmail, 'subject': cleanSubject},
        );
        return const BrevoSendResult(
          sent: true,
          messageId: 'dev-simulated-email',
          message: 'Email diproses pada mode development.',
        );
      }
      throw const UpstreamServiceException(
        'Konfigurasi layanan email transaksional belum tersedia di server.',
        503,
      );
    }

    // 3. Kirim ke Brevo REST API (https://api.brevo.com/v3/smtp/email)
    try {
      final uri = Uri.parse('https://api.brevo.com/v3/smtp/email');
      final payload = <String, dynamic>{
        'sender': {
          'name': config.brevoSenderName,
          'email': config.brevoSenderEmail,
        },
        'to': [
          {
            'email': cleanEmail,
            'name': toName.trim().isEmpty ? 'Penumpang TKA' : toName.trim(),
          },
        ],
        'subject': cleanSubject,
        'htmlContent': htmlContent,
      };

      final response = await _httpClient
          .post(
            uri,
            headers: {
              'api-key': config.brevoApiKey,
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _idempotencyCache[dedupFingerprint] = now;
        String? messageId;
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map) {
            messageId = decoded['messageId']?.toString();
          }
        } catch (_) {}

        return BrevoSendResult(
          sent: true,
          messageId: messageId,
          message: 'Email transaksional berhasil dikirim.',
        );
      }

      logger.error(
        'Brevo API mengembalikan status non-2xx',
        errorCategory: 'BREVO_UPSTREAM_ERROR',
        context: {'status_code': response.statusCode},
      );
      throw const UpstreamServiceException(
        'Layanan pengiriman email gagal memproses permintaan.',
        502,
      );
    } on BackendException {
      rethrow;
    } catch (e) {
      logger.error(
        'Timeout atau kegagalan jaringan saat menghubungi Brevo API',
        errorCategory: 'BREVO_NETWORK_ERROR',
        context: {'error': e.toString()},
      );
      throw const UpstreamServiceException(
        'Koneksi ke layanan pengiriman email mengalami timeout.',
        504,
      );
    }
  }

  void _cleanupIdempotencyCache(DateTime now) {
    _idempotencyCache.removeWhere(
      (_, sentAt) => now.difference(sentAt) >= idempotencyWindow,
    );
  }
}
