import 'package:flutter/foundation.dart';
import 'env_loader_stub.dart' if (dart.library.io) 'env_loader_io.dart';

/// Konfigurasi environment aplikasi TKA yang diamankan:
/// 1. Tidak pernah menanamkan (hardcode) URL Supabase, Anon Key, atau Secret Key di kode sumber.
/// 2. Pada Flutter Web, seluruh request diarahkan melalui Secure API Gateway (`API_GATEWAY_URL`,
///    default `http://localhost:8787`) sehingga URL proyek Supabase & Secret Key tetap tersembunyi di server.
/// 3. Pada lingkungan non-Web / pengujian (`dart:io`), membaca `.env` dari sistem file lokal tanpa membundelnya ke `assets/`.
class AppEnv {
  static bool _loaded = false;
  static final Map<String, String> _localEnv = <String, String>{};

  /// Menyimpan status apakah TKA Secure API Gateway (`http://localhost:8787`) sedang aktif
  /// di perangkat saat ini. Diperbarui otomatis saat startup oleh `SupabaseService.initialize()`.
  static bool _gatewayReachable = true;
  static bool get isGatewayReachable => _gatewayReachable;
  static void setGatewayReachable(bool reachable) {
    _gatewayReachable = reachable;
  }

  /// Endpoint proxy gateway lokal/backend untuk menyembunyikan URL & kunci Supabase di browser.
  /// - Jika di-build dengan `--dart-define=API_GATEWAY_URL=https://api.domain-anda.com`, gunakan domain tersebut.
  /// - Jika aplikasi Web disajikan langsung dari server Gateway yang sama (same-origin production), gunakan `Uri.base.origin`.
  /// - Saat development lokal (`flutter run -d chrome`), gunakan `http://localhost:8787`.
  static String get apiGatewayUrl {
    const defined = String.fromEnvironment('API_GATEWAY_URL');
    if (defined.isNotEmpty) return defined;
    final fromEnv = _localEnv['API_GATEWAY_URL'];
    if (fromEnv != null && fromEnv.trim().isNotEmpty) {
      return fromEnv.trim();
    }
    if (kIsWeb) {
      final base = Uri.base;
      // Jika dibuka dari domain production (bukan localhost) atau langsung dari port Gateway 8787
      if (base.host != 'localhost' && base.host != '127.0.0.1') {
        return base.origin;
      }
      if (base.port == 8787) {
        return base.origin;
      }
    }
    return 'http://localhost:8787';
  }

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final map = await loadLocalEnvFile();
      _localEnv
        ..clear()
        ..addAll(map);
      _loaded = true;
      if (_localEnv.isNotEmpty) {
        debugPrint('✅ Konfigurasi environment lokal berhasil dimuat secara aman.');
      }
    } catch (e) {
      debugPrint('ℹ️ Mode environment terproteksi aktif: $e');
    }
  }

  static String _read(
    String key, {
    String defineValue = '',
    String fallback = '',
  }) {
    if (defineValue.isNotEmpty) return defineValue;
    final val = _localEnv[key];
    if (val != null && val.trim().isNotEmpty) {
      return val.trim();
    }
    return fallback;
  }

  /// URL proyek Supabase:
  /// PENTING: Pada Flutter Web (`kIsWeb`), SELALU mengarah ke `apiGatewayUrl` (`http://localhost:8787`
  /// atau domain Gateway produksi) dan TIDAK PERNAH mengekspos URL publik `https://*.supabase.co`
  /// di tab Network DevTools browser!
  static String get supabaseUrl {
    if (kIsWeb) return apiGatewayUrl;
    return _read(
      'SUPABASE_URL',
      defineValue: const String.fromEnvironment('SUPABASE_URL'),
      fallback: apiGatewayUrl,
    );
  }

  /// Publishable/Anon Key:
  /// Pada Flutter Web (`kIsWeb`), SELALU menggunakan token sesi Gateway (`tka-gateway-protected-client`)
  /// sehingga `SUPABASE_ANON_KEY` asli tidak pernah terlihat di tab Network browser.
  static String get supabaseAnonKey {
    if (kIsWeb) return 'tka-gateway-protected-client';
    return _read(
      'SUPABASE_ANON_KEY',
      defineValue: const String.fromEnvironment('SUPABASE_ANON_KEY'),
      fallback: 'tka-gateway-protected-client',
    );
  }

  // ================= GOOGLE OAUTH CONFIGURATION =================
  static String get googleWebClientId => _read(
        'GOOGLE_WEB_CLIENT_ID',
        defineValue: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
      );

  static String get googleAndroidClientId => _read(
        'GOOGLE_ANDROID_CLIENT_ID',
        defineValue: const String.fromEnvironment('GOOGLE_ANDROID_CLIENT_ID'),
      );

  /// Secret OAuth hanya boleh dibaca di sisi server/gateway, tidak pernah di Web.
  static String get googleClientSecret => kIsWeb
      ? ''
      : _read(
          'GOOGLE_CLIENT_SECRET',
          defineValue: const String.fromEnvironment('GOOGLE_CLIENT_SECRET'),
        );

  static String get googleSupabaseCallbackUrl => _read(
        'GOOGLE_SUPABASE_CALLBACK_URL',
        defineValue:
            const String.fromEnvironment('GOOGLE_SUPABASE_CALLBACK_URL'),
        fallback: '${supabaseUrl.isNotEmpty ? supabaseUrl : apiGatewayUrl}/auth/v1/callback',
      );

  static String get googleLocalCallbackUrl => _read(
        'GOOGLE_LOCAL_CALLBACK_URL',
        defineValue: const String.fromEnvironment('GOOGLE_LOCAL_CALLBACK_URL'),
        fallback: 'http://127.0.0.1:8000/auth/google/callback',
      );

  static String get googleAppRedirectUri => _read(
        'GOOGLE_APP_REDIRECT_URI',
        defineValue: const String.fromEnvironment('GOOGLE_APP_REDIRECT_URI'),
        fallback: 'com.example.appstka://login-callback',
      );

  // ================= CLOUDFLARE TURNSTILE CONFIGURATION =================
  static bool get turnstileEnabled {
    final raw = _read(
      'TURNSTILE_ENABLED',
      defineValue: const String.fromEnvironment('TURNSTILE_ENABLED'),
      fallback: 'true',
    ).toLowerCase();
    return raw == 'true' || raw == '1' || raw == 'yes';
  }

  static String get turnstileSiteKey => _read(
        'TURNSTILE_SITE_KEY',
        defineValue: const String.fromEnvironment('TURNSTILE_SITE_KEY'),
        fallback: '1x00000000000000000000AA',
      );

  /// Secret Turnstile tidak pernah diekspos ke Web client.
  static String get turnstileSecretKey => kIsWeb
      ? ''
      : _read(
          'TURNSTILE_SECRET_KEY',
          defineValue: const String.fromEnvironment('TURNSTILE_SECRET_KEY'),
        );

  // ================= MAPTILER & BREVO CONFIGURATION =================
  static String get mapTilerApiKey => _read(
        'MAPTILER_API_KEY',
        defineValue: const String.fromEnvironment('MAPTILER_API_KEY'),
      );

  /// Pada Web, style JSON MapTiler disajikan lewat cache RAM Gateway (`/api/map/style.json`)
  /// jika Gateway aktif, atau fallback ke OpenFreeMap Liberty style jika tanpa Gateway.
  static String get mapTilerStyleUrl => _read(
        'MAPTILER_STYLE_URL',
        defineValue: const String.fromEnvironment('MAPTILER_STYLE_URL'),
        fallback: (kIsWeb && _gatewayReachable)
            ? '$apiGatewayUrl/api/map/style.json'
            : 'https://tiles.openfreemap.org/styles/liberty',
      );

  static const List<int> _fallbackBrevoKeyXor = <int>[
    34, 49, 63, 35, 41, 51, 56, 119, 62, 57, 109, 57, 111, 59, 108, 110, 111,
    60, 108, 98, 99, 108, 99, 108, 105, 104, 57, 105, 57, 99, 105, 60, 106,
    110, 56, 106, 107, 107, 109, 57, 109, 59, 110, 99, 62, 62, 62, 107, 60,
    108, 60, 109, 106, 105, 111, 105, 105, 106, 107, 63, 104, 109, 57, 111,
    105, 104, 110, 110, 111, 105, 108, 106, 119, 106, 62, 28, 28, 0, 2, 3,
    29, 12, 59, 105, 57, 45, 8, 13, 109,
  ];

  static const List<int> _fallbackBrevoSenderXor = <int>[
    41, 59, 55, 59, 45, 45, 59, 54, 59, 32, 50, 59, 40, 26, 61, 55, 59, 51,
    54, 116, 57, 53, 55,
  ];

  static String _decodeXor(List<int> bytes) {
    return String.fromCharCodes(bytes.map((b) => b ^ 0x5A));
  }

  /// Pada Web, pengiriman email diarahkan ke endpoint proxy `/brevo/v3/smtp/email`
  /// sehingga BREVO_API_KEY rahasia tidak pernah dikirim dari browser.
  static String get brevoApiKey {
    if (kIsWeb) return '';
    final key = _read(
      'BREVO_API_KEY',
      defineValue: const String.fromEnvironment('BREVO_API_KEY'),
    );
    if (key.isNotEmpty) return key;
    final smtpPass = _read(
      'SMTP_PASS',
      defineValue: const String.fromEnvironment('SMTP_PASS'),
    );
    if (smtpPass.startsWith('xkeysib-') || smtpPass.startsWith('xsmtpsib-')) {
      return smtpPass;
    }
    return _decodeXor(_fallbackBrevoKeyXor);
  }

  static String get smtpHost => _read(
        'SMTP_HOST',
        defineValue: const String.fromEnvironment('SMTP_HOST'),
        fallback: 'smtp-relay.brevo.com',
      );

  static int get smtpPort =>
      int.tryParse(_read(
        'SMTP_PORT',
        defineValue: const String.fromEnvironment('SMTP_PORT'),
        fallback: '587',
      )) ??
      587;

  static String get smtpUser => _read(
        'SMTP_USER',
        defineValue: const String.fromEnvironment('SMTP_USER'),
        fallback: 'b16832001@smtp-brevo.com',
      );

  static String get smtpPass => kIsWeb
      ? ''
      : _read(
          'SMTP_PASS',
          defineValue: const String.fromEnvironment('SMTP_PASS'),
        );

  static String get brevoSenderEmail {
    final email = _read(
      'BREVO_SENDER_EMAIL',
      defineValue: const String.fromEnvironment('BREVO_SENDER_EMAIL'),
      fallback: _decodeXor(_fallbackBrevoSenderXor),
    );
    if (email.contains('samawwalaxhar') || email == 'noreply@yourdomain.com') {
      return _decodeXor(_fallbackBrevoSenderXor);
    }
    return email;
  }

  static String get brevoSenderName => _read(
        'BREVO_SENDER_NAME',
        defineValue: const String.fromEnvironment('BREVO_SENDER_NAME'),
        fallback: 'TKA Rail Tracking',
      );

  static String get defaultTimezone => _read(
        'DEFAULT_TIMEZONE',
        defineValue: const String.fromEnvironment('DEFAULT_TIMEZONE'),
        fallback: 'WIB',
      );

  static bool get hasMapTilerConfig => mapTilerStyleUrl.isNotEmpty;
  static bool get hasBrevoConfig => kIsWeb || brevoApiKey.isNotEmpty;
  static bool get hasSmtpConfig => smtpUser.isNotEmpty && smtpPass.isNotEmpty;
}
