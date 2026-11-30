import '../../core/exceptions.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../middleware/rate_limit_middleware.dart';
import '../../services/brevo_service.dart';
import '../../utils/validators.dart';
import 'email_templates.dart';

class BrevoModule {
  final BackendBrevoService brevoService;
  final RateLimitMiddleware rateLimiter;

  const BrevoModule({required this.brevoService, required this.rateLimiter});

  static const Set<String> _allowedSubjectKeywords = {
    '[tka rail]',
    'tka rail',
    'e-ticket',
    'kode verifikasi',
    'reset kata sandi',
    'notifikasi keamanan',
    'selamat datang',
    'pembaruan profil',
    'konfirmasi pembayaran',
  };

  void registerRoutes(BackendRouter router) {
    router.addExact(['POST'], '/brevo/v3/smtp/email', handleSendEmail);
    router.addExact(['POST'], '/api/notifications/email', handleSendEmail);
  }

  Future<void> handleSendEmail(RequestContext ctx) async {
    final body = ctx.jsonBody;

    // 1. Ekstrak penerima dari struktur Brevo (`to: [{email, name}]`) atau struktur sederhana (`to_email`)
    String recipientEmail = '';
    String recipientName = 'Penumpang TKA';

    if (body['to'] is List && (body['to'] as List).isNotEmpty) {
      final firstTo = (body['to'] as List).first;
      if (firstTo is Map) {
        recipientEmail =
            firstTo['email']?.toString().trim().toLowerCase() ?? '';
        final rawName = firstTo['name']?.toString().trim() ?? '';
        if (rawName.isNotEmpty) recipientName = rawName;
      }
    } else if (body['to_email'] != null || body['email'] != null) {
      recipientEmail =
          (body['to_email'] ?? body['email'])
              ?.toString()
              .trim()
              .toLowerCase() ??
          '';
      final rawName =
          (body['to_name'] ?? body['name'])?.toString().trim() ?? '';
      if (rawName.isNotEmpty) recipientName = rawName;
    }

    if (!Validators.isValidEmail(recipientEmail)) {
      throw const ValidationException(
        'Alamat email tujuan tidak valid.',
        errorCode: 'INVALID_RECIPIENT_EMAIL',
      );
    }

    // 2. Rate limit per alamat email penerima (maks 6 email per 5 menit)
    rateLimiter.checkIdentifierLimit(
      category: 'brevo_recipient',
      identifier: recipientEmail,
      limit: 6,
      window: const Duration(minutes: 5),
      customMessage:
          'Frekuensi pengiriman email ke alamat ini melebihi batas aman.',
    );

    // 3. Validasi Subject & Template (Cegah Open Email Relay untuk spam bebas)
    final rawSubject = body['subject']?.toString().trim() ?? '';
    if (rawSubject.isEmpty || rawSubject.length > 180) {
      throw const ValidationException(
        'Subjek email wajib diisi dan maksimal 180 karakter.',
      );
    }

    final lowerSubject = rawSubject.toLowerCase();
    final isAllowedSubject = _allowedSubjectKeywords.any(
      (kw) => lowerSubject.contains(kw),
    );
    if (!isAllowedSubject) {
      throw const AuthorizationException(
        'Subjek atau kategori email tidak termasuk dalam template transaksional resmi TKA.',
      );
    }

    // 4. Siapkan HTML dari server-side template atau sanitasi konten HTML TKA
    String htmlContent;
    final templateType = body['template_type']?.toString().trim() ?? '';
    if (templateType.isNotEmpty) {
      htmlContent = EmailTemplates.buildGenericTransactionalHtml(
        title: body['title']?.toString() ?? rawSubject,
        greetingName: recipientName,
        bodyParagraph:
            body['message']?.toString() ??
            'Terima kasih telah menggunakan layanan TKA Rail.',
        highlightBadge: body['badge']?.toString(),
      );
    } else {
      final rawHtml = body['htmlContent']?.toString() ?? '';
      if (rawHtml.trim().isEmpty || rawHtml.length > 120000) {
        throw const ValidationException(
          'Konten email kosong atau melebihi batas ukuran.',
        );
      }
      // Tolak jika mengandung tag script, iframe, atau event handler berbahaya
      final lowerHtml = rawHtml.toLowerCase();
      if (lowerHtml.contains('<script') ||
          lowerHtml.contains('<iframe') ||
          lowerHtml.contains('javascript:') ||
          lowerHtml.contains('onerror=') ||
          lowerHtml.contains('onload=')) {
        throw const ValidationException(
          'Konten HTML email mengandung elemen yang dilarang oleh kebijakan keamanan.',
          errorCode: 'UNSAFE_EMAIL_HTML',
        );
      }
      htmlContent = rawHtml;
    }

    final idempotencyKey =
        ctx.request.headers.value('x-idempotency-key')?.trim() ??
        body['idempotency_key']?.toString().trim();

    final result = await brevoService.sendTransactionalEmail(
      toEmail: recipientEmail,
      toName: recipientName,
      subject: rawSubject,
      htmlContent: htmlContent,
      idempotencyKey: idempotencyKey,
    );

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: 201,
      requestId: ctx.requestId,
      body: {
        'success': result.sent,
        'deduplicated': result.deduplicated,
        'messageId': result.messageId ?? 'tka-transactional-ok',
        'message': result.message,
      },
    );
  }
}
