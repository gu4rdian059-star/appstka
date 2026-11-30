import '../../config/app_config.dart';
import '../../core/exceptions.dart';
import '../../core/logger.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../middleware/rate_limit_middleware.dart';
import '../../services/brevo_service.dart';
import '../../services/supabase_service.dart';
import '../../utils/security_utils.dart';
import '../../utils/validators.dart';
import '../brevo/email_templates.dart';

class _HashedOtpSession {
  final String email;
  final String? userId;
  final String otpHmacHash;
  final DateTime expiresAt;
  final DateTime createdAt;
  int attempts;

  _HashedOtpSession({
    required this.email,
    required this.userId,
    required this.otpHmacHash,
    required this.expiresAt,
    required this.createdAt,
  }) : attempts = 0;
}

class _HashedResetTokenSession {
  final String email;
  final String? userId;
  final String tokenSha256Hash;
  final DateTime expiresAt;

  const _HashedResetTokenSession({
    required this.email,
    required this.userId,
    required this.tokenSha256Hash,
    required this.expiresAt,
  });
}

class PasswordResetModule {
  final AppConfig config;
  final BackendSupabaseService supabaseService;
  final BackendBrevoService brevoService;
  final RateLimitMiddleware rateLimiter;
  final SafeLogger logger;

  /// Opsional: Jika true pada unit testing / development, selalu menganggap email terdaftar
  /// tanpa perlu memanggil jaringan Supabase.
  final bool Function(String email)? customUserExistsResolver;
  final Future<bool> Function(String email, String newPassword)?
  customPasswordUpdater;
  final void Function(String email, String otp)? onOtpGeneratedForTest;

  final Map<String, _HashedOtpSession> _otpSessions = {};
  final Map<String, _HashedResetTokenSession> _resetTokenSessions = {};

  PasswordResetModule({
    required this.config,
    required this.supabaseService,
    required this.brevoService,
    required this.rateLimiter,
    required this.logger,
    this.customUserExistsResolver,
    this.customPasswordUpdater,
    this.onOtpGeneratedForTest,
  });

  static const Duration otpValidityDuration = Duration(minutes: 15);
  static const Duration resetTokenValidityDuration = Duration(minutes: 10);
  static const Duration resendCooldownDuration = Duration(seconds: 60);
  static const int maxVerificationAttempts = 5;

  /// Pesan generik Anti-Enumeration (Opsi A — Bagian 7 Spesifikasi)
  static const String genericAntiEnumerationMessage =
      'Jika email terdaftar di sistem TKA, kode OTP 6 digit telah dikirimkan ke kotak masuk Anda.';

  void registerRoutes(BackendRouter router) {
    // Endpoint standar baru (Bagian 7 Spesifikasi)
    router.addExact(
      ['POST'],
      '/api/auth/password-reset/request',
      handleRequestOtp,
    );
    router.addExact(
      ['POST'],
      '/api/auth/password-reset/verify-otp',
      handleVerifyOtp,
    );
    router.addExact(
      ['POST'],
      '/api/auth/password-reset/confirm',
      handleConfirmNewPassword,
    );

    // Alias backward-compatible untuk aplikasi Flutter
    router.addExact(
      ['POST'],
      '/auth/v1/password-reset/request',
      handleRequestOtp,
    );
    router.addExact(
      ['POST'],
      '/auth/v1/password-reset/verify',
      handleVerifyOtp,
    );
    router.addExact(
      ['POST'],
      '/auth/v1/password-reset/confirm',
      handleConfirmNewPassword,
    );
  }

  /// TAHAP 1: Request OTP (`POST /api/auth/password-reset/request`)
  /// - Menerapkan Anti-Enumeration (selalu mengembalikan `200 OK` dengan pesan generik).
  /// - OTP 6 digit hanya dibuat dengan `Random.secure()` di backend.
  /// - Hanya menyimpan `HMAC-SHA256(pepper, "$email:$otp")` di memori (TIDAK PERNAH plaintext).
  Future<void> handleRequestOtp(RequestContext ctx) async {
    final body = ctx.jsonBody;
    final rawEmail = body['email']?.toString().trim().toLowerCase() ?? '';

    if (!Validators.isValidEmail(rawEmail)) {
      throw const ValidationException('Format alamat email tidak valid.');
    }

    final now = DateTime.now();
    _cleanupExpiredSessions(now);

    // Rate limit per alamat email (maks 3 permintaan per 15 menit)
    rateLimiter.checkIdentifierLimit(
      category: 'otp_req',
      identifier: rawEmail,
      limit: 3,
      window: const Duration(minutes: 15),
      customMessage:
          'Permintaan kode OTP untuk alamat email ini terlalu sering. Silakan tunggu beberapa menit.',
    );

    // Cooldown 60 detik antar pengiriman OTP pada email yang sama
    final existingOtp = _otpSessions[rawEmail];
    if (existingOtp != null &&
        now.difference(existingOtp.createdAt) < resendCooldownDuration) {
      await ApiResponse.sendJson(
        ctx.response,
        statusCode: 200,
        requestId: ctx.requestId,
        body: {'success': true, 'message': genericAntiEnumerationMessage},
      );
      return;
    }

    // Periksa apakah user terdaftar di Supabase secara server-side
    bool userExists = false;
    String? userId;
    if (customUserExistsResolver != null) {
      userExists = customUserExistsResolver!(rawEmail);
      userId = userExists ? 'user-$rawEmail' : null;
    } else {
      final lookup = await supabaseService.findRegisteredUserByEmail(rawEmail);
      userExists = lookup.exists;
      userId = lookup.userId;
    }

    String? devOtp;
    if (userExists) {
      final otpCode = SecurityUtils.generateSixDigitOtp();
      final otpHash = _computeOtpHmac(rawEmail, otpCode);

      // Batalkan reset_token lama jika user meminta OTP baru
      _resetTokenSessions.remove(rawEmail);

      _otpSessions[rawEmail] = _HashedOtpSession(
        email: rawEmail,
        userId: userId,
        otpHmacHash: otpHash,
        expiresAt: now.add(otpValidityDuration),
        createdAt: now,
      );

      if (config.isDevelopment) {
        devOtp = otpCode;
        logger.info(
          '🔑 [DEV OTP] Kode OTP Reset Kata Sandi untuk $rawEmail: $otpCode',
          context: {'email': rawEmail, 'otp': otpCode},
        );
      }

      if (onOtpGeneratedForTest != null) {
        onOtpGeneratedForTest!(rawEmail, otpCode);
      }

      final html = EmailTemplates.buildPasswordResetOtpHtml(
        recipientEmail: rawEmail,
        otpCode: otpCode,
        validMinutes: otpValidityDuration.inMinutes,
      );

      try {
        await brevoService.sendTransactionalEmail(
          toEmail: rawEmail,
          toName: rawEmail.split('@').first,
          subject: '[TKA Rail] Kode Verifikasi Reset Kata Sandi Anda',
          htmlContent: html,
          idempotencyKey: 'otp:$rawEmail:${now.millisecondsSinceEpoch ~/ 60000}',
        );
      } catch (e) {
        logger.error(
          'Gagal mengirim email reset password via Brevo: $e',
          errorCategory: 'BREVO_EMAIL_FAIL',
          context: {'email': rawEmail, 'error': e.toString()},
        );
      }
    }

    // Selalu kembalikan respons generik yang identik (Opsi A — Anti-Enumeration).
    // Pada mode development, sertakan dev_otp agar tester tidak terhambat jika platform email pihak ketiga disabled.
    final responseBody = <String, dynamic>{
      'success': true,
      'message': genericAntiEnumerationMessage,
      if (config.isDevelopment && devOtp != null) 'dev_otp': devOtp,
    };

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: 200,
      requestId: ctx.requestId,
      body: responseBody,
    );
  }

  /// TAHAP 2: Verifikasi OTP (`POST /api/auth/password-reset/verify-otp`)
  /// - Memverifikasi hash OTP secara constant-time.
  /// - Membatasi percobaan maksimal 5 kali (brute-force protection).
  /// - Menghapus OTP segera setelah berhasil diverifikasi (One-Time Use) dan
  ///   menerbitkan `reset_token` kriptografis yang di-hash dengan SHA-256.
  Future<void> handleVerifyOtp(RequestContext ctx) async {
    final body = ctx.jsonBody;
    final rawEmail = body['email']?.toString().trim().toLowerCase() ?? '';
    final rawOtp = body['otp']?.toString().trim() ?? '';

    if (!Validators.isValidEmail(rawEmail) ||
        !Validators.isValidSixDigitOtp(rawOtp)) {
      throw const ValidationException(
        'Email dan kode OTP 6 digit wajib diisi dengan format yang benar.',
      );
    }

    final now = DateTime.now();
    _cleanupExpiredSessions(now);

    final session = _otpSessions[rawEmail];
    if (session == null) {
      throw const ValidationException(
        'Kode OTP tidak valid, tidak ditemukan, atau telah kedaluwarsa. Silakan minta kode baru.',
        errorCode: 'OTP_INVALID_OR_EXPIRED',
      );
    }

    if (now.isAfter(session.expiresAt)) {
      _otpSessions.remove(rawEmail);
      throw const ValidationException(
        'Kode OTP telah kedaluwarsa (melebihi 15 menit). Silakan minta kode reset baru.',
        errorCode: 'OTP_EXPIRED',
      );
    }

    if (session.attempts >= maxVerificationAttempts) {
      _otpSessions.remove(rawEmail);
      throw const RateLimitException(
        message:
            'Batas maksimal 5 kali percobaan OTP telah terlampaui. Kode OTP dibatalkan demi keamanan.',
      );
    }

    session.attempts += 1;
    final candidateHash = _computeOtpHmac(rawEmail, rawOtp);
    final isMatch = SecurityUtils.constantTimeEquals(
      candidateHash,
      session.otpHmacHash,
    );

    if (!isMatch) {
      final remaining = maxVerificationAttempts - session.attempts;
      if (remaining <= 0) {
        _otpSessions.remove(rawEmail);
        throw const RateLimitException(
          message:
              'Kode OTP salah 5 kali berturut-turut. Kode OTP telah hangus, silakan minta kode baru.',
        );
      }
      throw ValidationException(
        'Kode OTP yang Anda masukkan salah. Sisa percobaan: $remaining kali.',
        errorCode: 'OTP_MISMATCH',
      );
    }

    // OTP Valid! Segera hapus sesi OTP agar tidak dapat digunakan kembali (One-Time Use)
    final verifiedUserId = session.userId;
    _otpSessions.remove(rawEmail);

    // Buat reset_token 48-hex dan simpan hanya SHA-256 hash-nya
    final rawResetToken = SecurityUtils.generateSecureHexToken(24);
    final tokenHash = SecurityUtils.sha256Hex(rawResetToken);

    _resetTokenSessions[rawEmail] = _HashedResetTokenSession(
      email: rawEmail,
      userId: verifiedUserId,
      tokenSha256Hash: tokenHash,
      expiresAt: now.add(resetTokenValidityDuration),
    );

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: 200,
      requestId: ctx.requestId,
      body: {
        'success': true,
        'reset_token': rawResetToken,
        'expires_in_seconds': resetTokenValidityDuration.inSeconds,
        'message':
            'Kode OTP terverifikasi. Silakan masukkan kata sandi baru Anda.',
      },
    );
  }

  /// TAHAP 3: Konfirmasi Kata Sandi Baru (`POST /api/auth/password-reset/confirm`)
  /// - Memverifikasi `reset_token` dengan constant-time SHA-256 hash comparison.
  /// - Segera menghapus sesi `reset_token` sebelum memperbarui password (mencegah replay attack).
  /// - Memperbarui password melalui Supabase Auth Admin API.
  Future<void> handleConfirmNewPassword(RequestContext ctx) async {
    final body = ctx.jsonBody;
    final rawEmail = body['email']?.toString().trim().toLowerCase() ?? '';
    final rawResetToken =
        (body['reset_token'] ?? body['resetToken'])?.toString().trim() ?? '';
    final newPassword =
        (body['new_password'] ?? body['newPassword'])?.toString() ?? '';

    if (!Validators.isValidEmail(rawEmail)) {
      throw const ValidationException('Format alamat email tidak valid.');
    }
    if (!Validators.isValidResetToken(rawResetToken)) {
      throw const ValidationException(
        'Token sesi reset kata sandi tidak valid.',
        errorCode: 'INVALID_RESET_TOKEN',
      );
    }

    final passwordCheck = Validators.validatePasswordStrength(newPassword);
    if (!passwordCheck.valid) {
      throw ValidationException(
        passwordCheck.reason ??
            'Kata sandi baru belum memenuhi syarat keamanan.',
        errorCode: 'WEAK_PASSWORD',
      );
    }

    final now = DateTime.now();
    _cleanupExpiredSessions(now);

    final tokenSession = _resetTokenSessions[rawEmail];
    if (tokenSession == null) {
      throw const ValidationException(
        'Sesi reset kata sandi tidak ditemukan atau sudah digunakan. Silakan ulangi verifikasi OTP.',
        errorCode: 'RESET_SESSION_NOT_FOUND',
      );
    }

    if (now.isAfter(tokenSession.expiresAt)) {
      _resetTokenSessions.remove(rawEmail);
      throw const ValidationException(
        'Sesi reset kata sandi telah kedaluwarsa (melebihi 10 menit). Silakan minta OTP baru.',
        errorCode: 'RESET_SESSION_EXPIRED',
      );
    }

    final candidateTokenHash = SecurityUtils.sha256Hex(rawResetToken);
    final isTokenValid = SecurityUtils.constantTimeEquals(
      candidateTokenHash,
      tokenSession.tokenSha256Hash,
    );

    if (!isTokenValid) {
      throw const ValidationException(
        'Token verifikasi reset kata sandi tidak cocok.',
        errorCode: 'RESET_TOKEN_MISMATCH',
      );
    }

    // Segera konsumsi/hapus token sebelum eksekusi untuk mencegah replay attack!
    final targetUserId = tokenSession.userId;
    _resetTokenSessions.remove(rawEmail);
    _otpSessions.remove(rawEmail);

    bool updated = false;
    if (customPasswordUpdater != null) {
      updated = await customPasswordUpdater!(rawEmail, newPassword);
    } else {
      updated = await supabaseService.adminUpdateUserPassword(
        email: rawEmail,
        userId: targetUserId,
        newPassword: newPassword,
      );
    }

    if (!updated) {
      logger.error(
        'Gagal memperbarui kata sandi pengguna di Supabase Auth',
        errorCategory: 'PASSWORD_RESET_UPDATE_FAILED',
      );
      throw const UpstreamServiceException(
        'Gagal memperbarui kata sandi pada layanan autentikasi. Silakan coba kembali.',
      );
    }

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: 200,
      requestId: ctx.requestId,
      body: {
        'success': true,
        'message':
            'Kata sandi Anda berhasil diperbarui. Silakan login menggunakan kata sandi baru.',
      },
    );
  }

  String _computeOtpHmac(String cleanEmail, String otpCode) {
    return SecurityUtils.hmacSha256Hex(
      secretPepper: config.otpHashPepper,
      message: '$cleanEmail:${otpCode.trim()}',
    );
  }

  void _cleanupExpiredSessions(DateTime now) {
    _otpSessions.removeWhere((_, s) => now.isAfter(s.expiresAt));
    _resetTokenSessions.removeWhere((_, s) => now.isAfter(s.expiresAt));
  }
}
