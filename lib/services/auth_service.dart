import 'dart:async';
import 'dart:convert';
import 'dart:io' if (dart.library.html) 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_env.dart';
import 'remote_backend_service.dart';
import 'security_guard.dart';
import 'session_service.dart';
import 'supabase_service.dart';

class AuthResult {
  final bool success;
  final String message;
  final User? user;

  const AuthResult({required this.success, required this.message, this.user});
}

class AuthService {
  static HttpServer? _desktopOAuthServer;

  /// Registrasi akun baru (Penumpang) menggunakan Supabase Auth & sinkronisasi ke `public.users`.
  /// - Tidak pernah menyimpan password pengguna di `SharedPreferences` atau `public.users`.
  /// - Automatic Cloud Failover hanya dijalankan jika terjadi gangguan konektivitas jaringan ke gateway,
  ///   dan tidak pernah melakukan retry buta apabila server mengembalikan error validasi (400/422).
  static Future<AuthResult> registerPassenger({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cleanEmail = SecurityGuard.sanitizeEmail(email);
    final cleanName = SecurityGuard.sanitizeText(name, maxLength: 120);
    final cleanPhone = SecurityGuard.sanitizePhone(phone);

    if (cleanEmail.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Format alamat email tidak valid.',
      );
    }

    final strength = SecurityGuard.evaluatePasswordStrength(password);
    if (strength.level == PasswordStrengthLevel.weak) {
      return const AuthResult(
        success: false,
        message:
            'Kata sandi minimal 8 karakter dan wajib mengandung kombinasi huruf serta angka.',
      );
    }

    await SupabaseService.initialize();

    try {
      final client = SupabaseService.client;
      final response = await client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {
          'full_name': cleanName,
          'phone': cleanPhone,
          'role': 'passenger',
        },
      );

      User? user = response.user;
      if (response.session == null) {
        try {
          final loginRes = await client.auth.signInWithPassword(
            email: cleanEmail,
            password: password,
          );
          user ??= loginRes.user;
        } catch (_) {}
      }

      final userId = user?.id;
      if (SecurityGuard.isValidUuid(userId)) {
        try {
          final payload = SecurityGuard.sanitizePayload(
            {
              'id': userId!.trim(),
              'email': cleanEmail,
              'full_name': cleanName,
              'phone': cleanPhone,
              'role': 'passenger',
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            },
            SecurityGuard.usersCoreColumns,
          );
          await client.from('users').upsert(payload);
        } catch (_) {}
      }

      await SessionService.saveRegisteredAccount(
        name: cleanName,
        email: cleanEmail,
        phone: cleanPhone,
      );
      await SessionService.setRememberMe(
        remember: true,
        identifier: cleanEmail,
      );

      return AuthResult(
        success: true,
        message: 'Registrasi berhasil! Silakan masuk dengan akun Anda.',
        user: user,
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _translateAuthError(e.message, cleanEmail),
      );
    } catch (e) {
      // Failover hanya jika terjadi kegagalan koneksi jaringan ke Gateway lokal/backend
      if (!RemoteBackendService.isNetworkError(e)) {
        return const AuthResult(
          success: false,
          message: 'Gagal memproses pendaftaran akun. Silakan coba kembali.',
        );
      }

      // Dalam mode Strict Gateway (default), jangan pernah melakukan request
      // langsung ke URL publik Supabase jika gateway lokal/remote tidak menyala.
      if (!AppEnv.allowDirectSupabaseFailover) {
        return AuthResult(
          success: false,
          message:
              'Tidak dapat terhubung ke TKA Backend Gateway (${AppEnv.remoteBackendUrl}). '
              'Pastikan server backend aktif (jalankan: dart run tool/run_dev.dart).',
        );
      }

      AppEnv.setGatewayReachable(false);
      return _failoverDirectCloudSignUp(
        cleanEmail: cleanEmail,
        cleanName: cleanName,
        cleanPhone: cleanPhone,
        password: password,
      );
    }
  }

  static Future<AuthResult> _failoverDirectCloudSignUp({
    required String cleanEmail,
    required String cleanName,
    required String cleanPhone,
    required String password,
  }) async {
    try {
      final cloudUrl = AppEnv.defaultCloudSupabaseUrl;
      final cloudKey = AppEnv.defaultCloudSupabaseAnonKey;
      final signUpResp = await http
          .post(
            Uri.parse('$cloudUrl/auth/v1/signup'),
            headers: {
              'apikey': cloudKey,
              'Authorization': 'Bearer $cloudKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': cleanEmail,
              'password': password,
              'data': {
                'full_name': cleanName,
                'phone': cleanPhone,
                'role': 'passenger',
              },
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(signUpResp.body);
      if (signUpResp.statusCode >= 200 &&
          signUpResp.statusCode < 300 &&
          decoded is Map) {
        final userObj =
            decoded['user'] is Map
                ? decoded['user'] as Map<String, dynamic>
                : decoded as Map<String, dynamic>;
        final userId = userObj['id']?.toString();

        if (SecurityGuard.isValidUuid(userId)) {
          final payload = SecurityGuard.sanitizePayload(
            {
              'id': userId!.trim(),
              'email': cleanEmail,
              'full_name': cleanName,
              'phone': cleanPhone,
              'role': 'passenger',
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            },
            SecurityGuard.usersCoreColumns,
          );
          await http.post(
            Uri.parse('$cloudUrl/rest/v1/users'),
            headers: {
              'apikey': cloudKey,
              'Authorization': 'Bearer ${decoded['access_token'] ?? cloudKey}',
              'Content-Type': 'application/json',
              'Prefer': 'resolution=merge-duplicates',
            },
            body: jsonEncode(payload),
          );
        }

        await SessionService.saveRegisteredAccount(
          name: cleanName,
          email: cleanEmail,
          phone: cleanPhone,
        );
        await SessionService.setRememberMe(
          remember: true,
          identifier: cleanEmail,
        );
        return const AuthResult(
          success: true,
          message: 'Registrasi berhasil! Silakan masuk dengan akun Anda.',
        );
      } else if (decoded is Map) {
        final errMsg =
            (decoded['msg'] ??
                    decoded['error_description'] ??
                    decoded['message'] ??
                    '')
                .toString();
        return AuthResult(
          success: false,
          message: _translateAuthError(errMsg, cleanEmail),
        );
      }
    } catch (_) {}

    return const AuthResult(
      success: false,
      message:
          'Tidak dapat terhubung ke layanan autentikasi. Periksa koneksi internet Anda.',
    );
  }

  /// Login akun penumpang menggunakan Supabase Auth.
  /// - Tidak pernah membuat sesi palsu ('Arya Pratama') jika autentikasi atau jaringan gagal.
  /// - Tidak pernah menyimpan password plaintext di `SharedPreferences`.
  static Future<AuthResult> loginUser({
    required String emailOrPhone,
    required String password,
    String? captchaToken,
  }) async {
    final cleanInput = emailOrPhone.trim();
    if (cleanInput.isEmpty || password.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Email dan kata sandi wajib diisi.',
      );
    }

    if (!cleanInput.contains('@')) {
      return const AuthResult(
        success: false,
        message: 'Gunakan alamat email terdaftar Anda untuk masuk.',
      );
    }

    final cleanEmail = cleanInput.toLowerCase();

    try {
      final client = SupabaseService.client;
      final response = await client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final user = response.user;
      if (user != null) {
        final metadata = user.userMetadata;
        String displayName = cleanEmail.split('@').first;
        if (metadata != null && metadata['full_name'] != null) {
          displayName = metadata['full_name'].toString();
        } else if (displayName.isNotEmpty) {
          displayName =
              displayName[0].toUpperCase() + displayName.substring(1);
        }

        await SessionService.saveUserSession(
          name: displayName,
          emailOrPhone: cleanEmail,
          userId: user.id,
        );

        try {
          var userRow =
              await client
                  .from('users')
                  .select('*')
                  .eq('email', cleanEmail)
                  .maybeSingle();
          if (userRow == null && SecurityGuard.isValidUuid(user.id)) {
            final phoneMeta = metadata?['phone']?.toString() ?? '';
            await client.from('users').upsert(
              SecurityGuard.sanitizePayload(
                {
                  'id': user.id,
                  'email': cleanEmail,
                  'full_name': displayName,
                  if (phoneMeta.isNotEmpty) 'phone': phoneMeta,
                  'role': (metadata?['role'] ?? 'passenger').toString(),
                  'created_at': DateTime.now().toIso8601String(),
                  'updated_at': DateTime.now().toIso8601String(),
                },
                SecurityGuard.usersCoreColumns,
              ),
            );
            userRow =
                await client
                    .from('users')
                    .select('*')
                    .eq('email', cleanEmail)
                    .maybeSingle();
          }
          if (userRow != null && userRow['balance'] != null) {
            final bal = (userRow['balance'] as num).toInt();
            await SessionService.setUserBalance(bal);
          }
        } catch (_) {}

        return AuthResult(
          success: true,
          message: 'Berhasil masuk ke akun.',
          user: user,
        );
      }
      return const AuthResult(
        success: false,
        message: 'Gagal memulai sesi pengguna.',
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _translateAuthError(e.message, cleanEmail),
      );
    } catch (e) {
      if (!RemoteBackendService.isNetworkError(e)) {
        return const AuthResult(
          success: false,
          message: 'Gagal memverifikasi kredensial login.',
        );
      }

      // Dalam mode Strict Gateway (default), jangan pernah melakukan request
      // langsung ke URL publik Supabase jika gateway lokal/remote tidak menyala.
      if (!AppEnv.allowDirectSupabaseFailover) {
        return AuthResult(
          success: false,
          message:
              'Tidak dapat terhubung ke TKA Backend Gateway (${AppEnv.remoteBackendUrl}). '
              'Pastikan server backend aktif (jalankan: dart run tool/run_dev.dart).',
        );
      }

      AppEnv.setGatewayReachable(false);
      return _failoverDirectCloudLogin(
        cleanEmail: cleanEmail,
        password: password,
      );
    }
  }

  static Future<AuthResult> _failoverDirectCloudLogin({
    required String cleanEmail,
    required String password,
  }) async {
    try {
      final cloudUrl = AppEnv.defaultCloudSupabaseUrl;
      final cloudKey = AppEnv.defaultCloudSupabaseAnonKey;
      final loginResp = await http
          .post(
            Uri.parse('$cloudUrl/auth/v1/token?grant_type=password'),
            headers: {
              'apikey': cloudKey,
              'Authorization': 'Bearer $cloudKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': cleanEmail, 'password': password}),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(loginResp.body);
      if (loginResp.statusCode >= 200 &&
          loginResp.statusCode < 300 &&
          decoded is Map &&
          decoded['user'] is Map) {
        final userObj = decoded['user'] as Map<String, dynamic>;
        final meta =
            userObj['user_metadata'] is Map
                ? userObj['user_metadata'] as Map<String, dynamic>
                : const <String, dynamic>{};
        final displayName =
            (meta['full_name'] ?? cleanEmail.split('@').first).toString();
        await SessionService.saveUserSession(
          name: displayName,
          emailOrPhone: cleanEmail,
          userId: userObj['id']?.toString(),
        );
        return const AuthResult(
          success: true,
          message: 'Berhasil masuk ke akun.',
        );
      } else if (decoded is Map) {
        final errMsg =
            (decoded['msg'] ??
                    decoded['error_description'] ??
                    decoded['message'] ??
                    '')
                .toString();
        return AuthResult(
          success: false,
          message: _translateAuthError(errMsg, cleanEmail),
        );
      }
    } catch (_) {}

    return const AuthResult(
      success: false,
      message:
          'Tidak dapat terhubung ke server autentikasi. Periksa koneksi internet Anda.',
    );
  }

  static String _translateAuthError(String rawMessage, String email) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi yang Anda masukkan salah.';
    }
    if (lower.contains('already registered') ||
        lower.contains('user already registered')) {
      return 'Email $email sudah terdaftar. Silakan langsung login.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Silakan periksa kotak masuk email Anda.';
    }
    if (lower.contains('password should be at least')) {
      return 'Kata sandi minimal harus 8 karakter.';
    }
    if (lower.contains('rate limit') || lower.contains('too many requests')) {
      return 'Terlalu banyak percobaan dalam waktu singkat. Silakan tunggu beberapa saat.';
    }
    return rawMessage.isNotEmpty
        ? rawMessage
        : 'Autentikasi gagal diproses. Silakan coba lagi.';
  }

  /// Memulai alur Login Google OAuth melalui Supabase Auth (mempertahankan PKCE flow).
  static Future<bool> launchGoogleOAuth() async {
    try {
      final client = SupabaseService.client;
      String? redirectUri;

      await SupabaseService.setPendingGoogleOAuth(true);

      if (kIsWeb) {
        redirectUri = Uri.base.origin;
      } else if (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux) {
        redirectUri = await _startDesktopLoopbackServer();
      } else {
        redirectUri = AppEnv.googleAppRedirectUri;
      }

      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: redirectUri,
        queryParams: const {
          'access_type': 'offline',
          'prompt': 'select_account',
        },
      );
      if (!launched) {
        await SupabaseService.setPendingGoogleOAuth(false);
      }
      return launched;
    } catch (e) {
      await SupabaseService.setPendingGoogleOAuth(false);
      debugPrint('⚠️ Catatan launchGoogleOAuth Supabase: $e');
      return false;
    }
  }

  static Future<String> _startDesktopLoopbackServer() async {
    try {
      await _desktopOAuthServer?.close(force: true);
      _desktopOAuthServer = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        5500,
        shared: true,
      );

      _desktopOAuthServer!.listen((HttpRequest request) async {
        final uri = request.uri;
        final code = uri.queryParameters['code'];
        final errorDesc =
            uri.queryParameters['error_description'] ??
            uri.queryParameters['error'];

        request.response.headers.contentType = ContentType.html;
        if (code != null && code.isNotEmpty) {
          request.response.write('''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8" />
  <title>Login Google Berhasil - TKA</title>
  <style>
    body { font-family: system-ui, sans-serif; background: #F4F6FA; display: flex; align-items: center; justify-content: center; height: 100vh; margin: 0; }
    .card { background: #fff; padding: 32px 36px; border-radius: 20px; box-shadow: 0 10px 30px rgba(6,32,86,0.10); text-align: center; max-width: 420px; }
    .badge { width: 64px; height: 64px; border-radius: 50%; background: #10B981; color: #fff; font-size: 32px; display: inline-flex; align-items: center; justify-content: center; margin-bottom: 16px; }
    h2 { color: #062056; margin: 0 0 8px; }
    p { color: #64748B; font-size: 14px; line-height: 1.5; margin: 0; }
  </style>
</head>
<body>
  <div class="card">
    <div class="badge">✓</div>
    <h2>Login Google Berhasil!</h2>
    <p>Akun Google Anda telah terhubung dengan aplikasi <b>TKA (Tiket Kereta Api)</b>. Silakan kembali ke jendela aplikasi TKA.</p>
  </div>
  <script>setTimeout(() => window.close(), 2500);</script>
</body>
</html>
''');
          await request.response.close();

          try {
            final fullUrl = Uri.parse(
              'http://localhost:5500${uri.path}?${uri.query}',
            );
            await SupabaseService.client.auth.getSessionFromUrl(fullUrl);
          } catch (_) {}
          await _desktopOAuthServer?.close(force: true);
          _desktopOAuthServer = null;
        } else if (errorDesc != null) {
          final safeErr = SecurityGuard.escapeHtml(errorDesc);
          request.response.write(
            '<html><body><h3>Gagal Login Google: $safeErr</h3></body></html>',
          );
          await request.response.close();
        } else {
          request.response.write(
            '<html><body><p>Memproses autentikasi Google TKA...</p></body></html>',
          );
          await request.response.close();
        }
      });

      return 'http://localhost:5500';
    } catch (_) {
      return AppEnv.googleAppRedirectUri;
    }
  }

  /// Menyinkronkan sesi User yang baru berhasil login melalui Google OAuth Callback
  static Future<AuthResult> syncGoogleUserSession(User user) async {
    final email = (user.email ?? 'google.user@gmail.com').trim().toLowerCase();
    final meta = user.userMetadata ?? {};
    String fullName =
        (meta['full_name'] ?? meta['name'] ?? email.split('@').first)
            .toString()
            .trim();
    if (fullName.isEmpty) {
      fullName = 'Pengguna Google TKA';
    }

    await SessionService.saveUserSession(
      name: fullName,
      emailOrPhone: email,
      userId: user.id,
    );

    try {
      final client = SupabaseService.client;
      await client.from('users').upsert(
        SecurityGuard.sanitizePayload(
          {
            'id': user.id,
            'email': email,
            'full_name': fullName,
            'role': 'passenger',
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          },
          SecurityGuard.usersCoreColumns,
        ),
      );
      final userRow =
          await client
              .from('users')
              .select('*')
              .eq('email', email)
              .maybeSingle();
      if (userRow != null && userRow['balance'] != null) {
        await SessionService.setUserBalance((userRow['balance'] as num).toInt());
      }
    } catch (_) {}

    return AuthResult(
      success: true,
      message: 'Berhasil masuk dengan akun Google ($email).',
      user: user,
    );
  }

  /// Menyelesaikan login akun Google dan menyinkronkan ke Supabase
  static Future<AuthResult> loginWithGoogleAccount({
    required String email,
    required String fullName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName =
        fullName.trim().isEmpty
            ? cleanEmail.split('@').first
            : fullName.trim();

    String userId = 'google-${DateTime.now().millisecondsSinceEpoch}';

    try {
      final client = SupabaseService.client;
      if (client.auth.currentUser != null) {
        userId = client.auth.currentUser!.id;
      }
      if (SecurityGuard.isValidUuid(userId)) {
        await client.from('users').upsert(
          SecurityGuard.sanitizePayload(
            {
              'id': userId,
              'email': cleanEmail,
              'full_name': cleanName,
              'role': 'passenger',
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            },
            SecurityGuard.usersCoreColumns,
          ),
        );
      }
    } catch (_) {}

    await SessionService.saveUserSession(
      name: cleanName,
      emailOrPhone: cleanEmail,
      userId: userId,
    );

    return AuthResult(
      success: true,
      message: 'Berhasil masuk dengan Google ($cleanEmail).',
    );
  }

  /// Mengembalikan sesi Supabase Auth yang aktif (dikelola oleh Supabase Flutter SDK).
  /// Tidak lagi menyimpan atau mengirim ulang password plaintext dari penyimpanan lokal.
  static Future<User?> ensureSupabaseAuthSession() async {
    try {
      if (!SupabaseService.isInitialized) return null;
      final client = SupabaseService.client;
      if (client.auth.currentUser != null) {
        return client.auth.currentUser;
      }
      final session = client.auth.currentSession;
      if (session?.refreshToken != null) {
        final refreshed = await client.auth.refreshSession();
        return refreshed.user;
      }
    } catch (_) {}
    return null;
  }

  // ================= PASSWORD RESET 3-TAHAP VIA REMOTE DART BACKEND =================
  // Seluruh operasi pembuatan OTP, hashing HMAC-SHA256, verifikasi OTP, dan perubahan
  // password dijalankan 100% di Remote Dart Backend (TANPA pembuatan OTP di client).

  /// TAHAP 1: Permintaan Reset Password (`POST /api/auth/password-reset/request`).
  /// Menggunakan kebijakan Anti-Enumeration (Opsi A) dari Remote Dart Backend.
  static Future<({bool success, String message, String? otpCode})>
      requestPasswordReset(String email) async {
    final cleanEmail = SecurityGuard.sanitizeEmail(email);
    if (cleanEmail.isEmpty) {
      return (
        success: false,
        message:
            'Harap masukkan alamat email yang valid (contoh: nama@email.com).',
        otpCode: null,
      );
    }

    final result = await RemoteBackendService.requestPasswordResetOtp(
      cleanEmail,
    );
    return (
      success: result.success,
      message: result.message,
      otpCode: result.devOtp,
    );
  }

  /// TAHAP 2: Verifikasi Kode OTP 6 Digit (`POST /api/auth/password-reset/verify-otp`).
  static Future<({bool valid, String message, String? resetToken})>
      verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    final cleanEmail = SecurityGuard.sanitizeEmail(email);
    final cleanOtp = otp.trim();

    if (cleanEmail.isEmpty) {
      return (
        valid: false,
        message: 'Alamat email tidak valid.',
        resetToken: null,
      );
    }

    if (!RegExp(r'^\d{6}$').hasMatch(cleanOtp)) {
      return (
        valid: false,
        message: 'Kode OTP harus berupa 6 digit angka.',
        resetToken: null,
      );
    }

    return RemoteBackendService.verifyPasswordResetOtp(
      email: cleanEmail,
      otp: cleanOtp,
    );
  }

  /// TAHAP 3: Konfirmasi Kata Sandi Baru (`POST /api/auth/password-reset/confirm`).
  static Future<({bool success, String message})> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String newPassword,
    String? resetToken,
  }) async {
    final cleanEmail = SecurityGuard.sanitizeEmail(email);
    final cleanToken = (resetToken ?? '').trim();

    if (cleanEmail.isEmpty) {
      return (success: false, message: 'Alamat email tidak valid.');
    }

    final strength = SecurityGuard.evaluatePasswordStrength(newPassword);
    if (strength.level == PasswordStrengthLevel.weak) {
      return (
        success: false,
        message:
            'Kata sandi baru minimal 8 karakter dan wajib mengandung kombinasi huruf serta angka.',
      );
    }

    if (cleanToken.isEmpty) {
      return (
        success: false,
        message:
            'Sesi verifikasi OTP tidak ditemukan. Silakan ulangi verifikasi kode OTP.',
      );
    }

    final res = await RemoteBackendService.confirmPasswordReset(
      email: cleanEmail,
      resetToken: cleanToken,
      newPassword: newPassword,
    );

    if (res.success) {
      await SessionService.consumePasswordResetOtp(cleanEmail);
    }
    return res;
  }
}
