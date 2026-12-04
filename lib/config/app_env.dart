import 'package:flutter/foundation.dart';
import 'env_loader_stub.dart' if (dart.library.io) 'env_loader_io.dart';

/// Konfigurasi environment aplikasi Flutter TKA yang aman:
/// - HANYA menyimpan konfigurasi publik client (`REMOTE_BACKEND_URL`, `SUPABASE_URL`,
///   `SUPABASE_PUBLISHABLE_KEY`, `TURNSTILE_SITE_KEY`).
/// - TIDAK PERNAH menyimpan server secret (`SUPABASE_SECRET_KEY`, `SUPABASE_SERVICE_ROLE_KEY`,
///   `BREVO_API_KEY`, `TURNSTILE_SECRET_KEY`, atau array XOR secret).
class AppEnv {
  static bool _loaded = false;
  static final Map<String, String> _localEnv = <String, String>{};

  /// Kredensial Publishable Supabase untuk koneksi user-scoped yang dilindungi Row-Level Security (RLS).
  /// Publishable key dirancang untuk client-side dan TIDAK memiliki hak bypass RLS.
  static const String defaultCloudSupabaseUrl =
      'https://lbjpvbwmctzuhkqdidpt.supabase.co';
  static const String defaultCloudSupabaseAnonKey =
      'sb_publishable_hjlSBckeJ06uoUd6BOdTHA_WhNjy8u1';

  /// Status apakah Remote Dart Backend / Local Gateway sedang dapat dihubungi.
  static bool _gatewayReachable = true;
  static bool get isGatewayReachable => _gatewayReachable;
  static void setGatewayReachable(bool reachable) {
    _gatewayReachable = reachable;
  }

  /// URL utama Remote Dart Backend (tempat operasi privileged & server secret berada).
  static String get remoteBackendUrl {
    const definedRemote = String.fromEnvironment('REMOTE_BACKEND_URL');
    if (definedRemote.isNotEmpty) return _stripTrailingSlash(definedRemote);

    const definedGateway = String.fromEnvironment('API_GATEWAY_URL');
    if (definedGateway.isNotEmpty) return _stripTrailingSlash(definedGateway);

    final fromEnvRemote = _localEnv['REMOTE_BACKEND_URL'];
    if (fromEnvRemote != null && fromEnvRemote.trim().isNotEmpty) {
      return _stripTrailingSlash(fromEnvRemote.trim());
    }

    final fromEnvGateway = _localEnv['API_GATEWAY_URL'];
    if (fromEnvGateway != null && fromEnvGateway.trim().isNotEmpty) {
      return _stripTrailingSlash(fromEnvGateway.trim());
    }

    if (kIsWeb) {
      final base = Uri.base;
      if (base.host != 'localhost' && base.host != '127.0.0.1') {
        return _stripTrailingSlash(base.origin);
      }
    }
    return 'http://localhost:8787';
  }

  /// Alias kompatibilitas untuk `remoteBackendUrl`.
  static String get apiGatewayUrl => remoteBackendUrl;

  static String _stripTrailingSlash(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final map = await loadLocalEnvFile();
      _localEnv
        ..clear()
        ..addAll(map);
      _loaded = true;
    } catch (_) {}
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

  /// Token identitas non-rahasia untuk komunikasi client -> TKA Remote Dart Backend.
  /// Remote Dart Backend yang akan menyuntikkan Publishable Key asli di sisi server
  /// sambil tetap mempertahankan JWT user & Row-Level Security (RLS) Supabase.
  static const String gatewayProtectedClientKey =
      'tka-gateway-protected-client';

  /// Secara default `false` agar aplikasi Flutter SELALU mengarahkan seluruh request
  /// melalui Remote Dart Backend (`remoteBackendUrl` / `http://localhost:8787`) dan
  /// TIDAK PERNAH membocorkan URL `https://*.supabase.co` atau `sb_publishable_*`
  /// ke tab Network browser.
  static bool get allowDirectSupabaseFailover {
    const raw = String.fromEnvironment(
      'ALLOW_DIRECT_SUPABASE_FAILOVER',
      defaultValue: 'false',
    );
    return raw.toLowerCase() == 'true' || raw == '1';
  }

  /// URL proyek Supabase yang digunakan oleh `Supabase.initialize`:
  /// - SELALU menggunakan `remoteBackendUrl` (contoh: `http://localhost:8787`)
  ///   agar domain upstream Supabase tidak terekspos di Network tab browser.
  /// - Failover langsung ke cloud hanya aktif jika `ALLOW_DIRECT_SUPABASE_FAILOVER=true`.
  static String get supabaseUrl {
    if (_gatewayReachable || !allowDirectSupabaseFailover) {
      return remoteBackendUrl;
    }
    return _read(
      'SUPABASE_URL',
      defineValue: const String.fromEnvironment('SUPABASE_URL'),
      fallback: defaultCloudSupabaseUrl,
    );
  }

  /// Key yang dikirim oleh Flutter client pada header `apikey`:
  /// - Saat melewati Remote Dart Backend (default), menggunakan token non-rahasia
  ///   `tka-gateway-protected-client` sehingga key Supabase asli TIDAK terlihat di browser.
  /// - Remote Dart Backend otomatis menukarnya dengan `SUPABASE_PUBLISHABLE_KEY` di server.
  static String get supabaseAnonKey {
    if (_gatewayReachable || !allowDirectSupabaseFailover) {
      return gatewayProtectedClientKey;
    }
    const definedPub = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (definedPub.isNotEmpty) return definedPub;

    const definedAnon = String.fromEnvironment('SUPABASE_ANON_KEY');
    if (definedAnon.isNotEmpty) return definedAnon;

    final envPub = _localEnv['SUPABASE_PUBLISHABLE_KEY'];
    if (envPub != null && envPub.trim().isNotEmpty) return envPub.trim();

    return _read(
      'SUPABASE_ANON_KEY',
      fallback: defaultCloudSupabaseAnonKey,
    );
  }

  // ================= GOOGLE OAUTH PUBLIC CONFIGURATION =================
  static String get googleWebClientId => _read(
        'GOOGLE_WEB_CLIENT_ID',
        defineValue: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
      );

  static String get googleAndroidClientId => _read(
        'GOOGLE_ANDROID_CLIENT_ID',
        defineValue: const String.fromEnvironment('GOOGLE_ANDROID_CLIENT_ID'),
      );

  static String get googleSupabaseCallbackUrl => _read(
        'GOOGLE_SUPABASE_CALLBACK_URL',
        defineValue:
            const String.fromEnvironment('GOOGLE_SUPABASE_CALLBACK_URL'),
        fallback: '$supabaseUrl/auth/v1/callback',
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

  // ================= CLOUDFLARE TURNSTILE PUBLIC SITE KEY =================
  static bool get turnstileEnabled {
    final raw = _read(
      'TURNSTILE_ENABLED',
      defineValue: const String.fromEnvironment('TURNSTILE_ENABLED'),
      fallback: 'true',
    ).toLowerCase();
    return raw == 'true' || raw == '1' || raw == 'yes';
  }

  /// Hanya Site Key (publik) yang boleh berada di aplikasi Flutter.
  /// Secret Key Turnstile hanya berada di Remote Dart Backend.
  static String get turnstileSiteKey => _read(
        'TURNSTILE_SITE_KEY',
        defineValue: const String.fromEnvironment('TURNSTILE_SITE_KEY'),
        fallback: '1x00000000000000000000AA',
      );

  // ================= MAPTILER & MAPLIBRE PUBLIC STYLE URL =================
  static String get mapTilerStyleUrl {
    if (_gatewayReachable) {
      return '$remoteBackendUrl/api/map/style.json';
    }
    return _read(
      'MAPTILER_STYLE_URL',
      defineValue: const String.fromEnvironment('MAPTILER_STYLE_URL'),
      fallback: 'https://tiles.openfreemap.org/styles/liberty',
    );
  }

  static String get brevoSenderName => _read(
        'BREVO_SENDER_NAME',
        defineValue: const String.fromEnvironment('BREVO_SENDER_NAME'),
        fallback: 'TKA Rail Official',
      );

  static String get defaultTimezone => _read(
        'DEFAULT_TIMEZONE',
        defineValue: const String.fromEnvironment('DEFAULT_TIMEZONE'),
        fallback: 'WIB',
      );

  static bool get hasMapTilerConfig => mapTilerStyleUrl.isNotEmpty;
}
