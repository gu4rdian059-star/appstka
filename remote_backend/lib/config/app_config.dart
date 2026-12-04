import 'dart:io';

import '../core/exceptions.dart';
import '../utils/security_utils.dart';

enum AppEnvironment { development, staging, production }

class AppConfig {
  final AppEnvironment environment;
  final String host;
  final int port;
  final List<String> allowedOrigins;

  final String supabaseUrl;
  final String supabasePublishableKey;
  final String supabaseSecretKey;

  final String brevoApiKey;
  final String brevoSenderEmail;
  final String brevoSenderName;

  final String turnstileSecretKey;
  final String turnstileExpectedHostname;

  final String maptilerApiKey;
  final String maptilerStyleUrl;

  final String otpHashPepper;
  final String? staticWebBuildDir;

  const AppConfig({
    required this.environment,
    required this.host,
    required this.port,
    required this.allowedOrigins,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.supabaseSecretKey,
    required this.brevoApiKey,
    required this.brevoSenderEmail,
    required this.brevoSenderName,
    required this.turnstileSecretKey,
    required this.turnstileExpectedHostname,
    required this.maptilerApiKey,
    required this.maptilerStyleUrl,
    required this.otpHashPepper,
    this.staticWebBuildDir,
  });

  bool get isDevelopment => environment == AppEnvironment.development;
  bool get isStaging => environment == AppEnvironment.staging;
  bool get isProduction => environment == AppEnvironment.production;

  static const String cloudflareAlwaysPassTestSecret =
      '1x0000000000000000000000000000000AA';

  /// Nilai publik non-rahasia khusus fallback mode `development` lokal agar
  /// developer yang baru `git pull` tanpa file `.env` tetap dapat menyalakan
  /// Gateway (Auth/DB RLS/Maps/Turnstile) di localhost:8787 tanpa expose link Supabase.
  static const String devDefaultPublicSupabaseUrl =
      'https://lbjpvbwmctzuhkqdidpt.supabase.co';
  static const String devDefaultPublicSupabasePublishableKey =
      'sb_publishable_hjlSBckeJ06uoUd6BOdTHA_WhNjy8u1';

  /// Membaca konfigurasi dari file `.env` (jika tersedia) dan `Platform.environment`,
  /// lalu memvalidasi seluruh variabel penting sebelum server diizinkan berjalan.
  static AppConfig load({
    Map<String, String>? overrides,
    List<String> dotEnvPaths = const ['.env', '../.env'],
  }) {
    final fileVars = <String, String>{};
    for (final path in dotEnvPaths) {
      final file = File(path);
      if (file.existsSync()) {
        _parseDotEnvFile(file, fileVars);
      }
    }

    final merged = <String, String>{
      ...fileVars,
      ...Platform.environment,
      if (overrides != null) ...overrides,
    };

    String readVar(String key, [List<String> aliases = const []]) {
      final primary = merged[key]?.trim() ?? '';
      if (primary.isNotEmpty) return primary;
      for (final alias in aliases) {
        final v = merged[alias]?.trim() ?? '';
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    final rawEnv =
        readVar('ENVIRONMENT', ['APP_ENV', 'DART_ENV']).toLowerCase();
    final AppEnvironment env;
    if (rawEnv == 'production' || rawEnv == 'prod') {
      env = AppEnvironment.production;
    } else if (rawEnv == 'staging' || rawEnv == 'stage') {
      env = AppEnvironment.staging;
    } else if (rawEnv.isEmpty || rawEnv == 'development' || rawEnv == 'dev') {
      env = AppEnvironment.development;
    } else {
      throw ConfigurationException(
        'Nilai ENVIRONMENT tidak valid: "$rawEnv". Gunakan development, staging, atau production.',
      );
    }

    final host = readVar('HOST').isEmpty ? '0.0.0.0' : readVar('HOST');
    final rawPort = readVar('PORT', ['GATEWAY_PORT']);
    final port = rawPort.isEmpty ? 8787 : int.tryParse(rawPort);
    if (port == null || port <= 0 || port > 65535) {
      throw ConfigurationException('Nilai PORT tidak valid: "$rawPort".');
    }

    final rawOrigins = readVar('ALLOWED_ORIGINS');
    final allowedOrigins =
        rawOrigins.isEmpty
            ? <String>[
              'http://localhost:5500',
              'http://127.0.0.1:5500',
              'http://localhost:3000',
              'http://localhost:8787',
            ]
            : rawOrigins
                .split(',')
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList(growable: false);

    if (env == AppEnvironment.production && allowedOrigins.contains('*')) {
      throw ConfigurationException(
        'ALLOWED_ORIGINS tidak boleh berisi wildcard "*" pada environment production.',
      );
    }

    var supabaseUrl = readVar('SUPABASE_URL', ['UPSTREAM_SUPABASE_URL']);
    if (supabaseUrl.isEmpty && env == AppEnvironment.development) {
      supabaseUrl = devDefaultPublicSupabaseUrl;
    }
    if (supabaseUrl.endsWith('/')) {
      supabaseUrl = supabaseUrl.substring(0, supabaseUrl.length - 1);
    }

    var supabasePublishableKey = readVar('SUPABASE_PUBLISHABLE_KEY', [
      'SUPABASE_ANON_KEY',
    ]);
    if (supabasePublishableKey.isEmpty && env == AppEnvironment.development) {
      supabasePublishableKey = devDefaultPublicSupabasePublishableKey;
    }
    final supabaseSecretKey = readVar('SUPABASE_SECRET_KEY', [
      'SUPABASE_SERVICE_ROLE_KEY',
    ]);

    final brevoApiKey = readVar('BREVO_API_KEY');
    final brevoSenderEmail =
        readVar('BREVO_SENDER_EMAIL').isEmpty
            ? 'noreply@tkarail.id'
            : readVar('BREVO_SENDER_EMAIL');
    final brevoSenderName =
        readVar('BREVO_SENDER_NAME').isEmpty
            ? 'TKA Rail Official'
            : readVar('BREVO_SENDER_NAME');

    var turnstileSecretKey = readVar('TURNSTILE_SECRET_KEY');
    if (turnstileSecretKey.isEmpty && env == AppEnvironment.development) {
      turnstileSecretKey = cloudflareAlwaysPassTestSecret;
    }
    final turnstileExpectedHostname = readVar('TURNSTILE_EXPECTED_HOSTNAME');

    final maptilerApiKey = readVar('MAPTILER_API_KEY');
    final maptilerStyleUrl = readVar('MAPTILER_STYLE_URL');

    final configuredPepper = readVar('OTP_HASH_PEPPER');
    final otpHashPepper =
        configuredPepper.isNotEmpty
            ? configuredPepper
            : SecurityUtils.generateSecureHexToken(32);

    // Validasi ketat konfigurasi wajib
    final missing = <String>[];
    if (supabaseUrl.isEmpty) missing.add('SUPABASE_URL');
    if (supabasePublishableKey.isEmpty) {
      missing.add('SUPABASE_PUBLISHABLE_KEY (atau SUPABASE_ANON_KEY)');
    }
    if (turnstileSecretKey.isEmpty) missing.add('TURNSTILE_SECRET_KEY');

    if (env != AppEnvironment.development) {
      if (supabaseSecretKey.isEmpty) {
        missing.add('SUPABASE_SECRET_KEY (atau SUPABASE_SERVICE_ROLE_KEY)');
      }
      if (brevoApiKey.isEmpty) missing.add('BREVO_API_KEY');
      if (configuredPepper.length < 16) {
        missing.add(
          'OTP_HASH_PEPPER (minimal 16 karakter di staging/production)',
        );
      }
    }

    if (missing.isNotEmpty) {
      throw ConfigurationException(
        'Konfigurasi wajib belum lengkap: ${missing.join(', ')}. '
        'Periksa file .env atau environment variables server.',
      );
    }

    final parsedSupabaseUri = Uri.tryParse(supabaseUrl);
    if (parsedSupabaseUri == null ||
        !parsedSupabaseUri.hasScheme ||
        (parsedSupabaseUri.scheme != 'https' &&
            parsedSupabaseUri.scheme != 'http')) {
      throw ConfigurationException('Format SUPABASE_URL tidak valid.');
    }

    if (env == AppEnvironment.production &&
        parsedSupabaseUri.scheme != 'https') {
      throw ConfigurationException(
        'SUPABASE_URL wajib menggunakan HTTPS pada environment production.',
      );
    }

    if (supabasePublishableKey == supabaseSecretKey) {
      throw ConfigurationException(
        'SUPABASE_PUBLISHABLE_KEY dan SUPABASE_SECRET_KEY tidak boleh menggunakan nilai yang sama.',
      );
    }

    if (env == AppEnvironment.production &&
        turnstileSecretKey == cloudflareAlwaysPassTestSecret) {
      throw ConfigurationException(
        'TURNSTILE_SECRET_KEY masih menggunakan testing key Cloudflare pada environment production.',
      );
    }

    return AppConfig(
      environment: env,
      host: host,
      port: port,
      allowedOrigins: allowedOrigins,
      supabaseUrl: supabaseUrl,
      supabasePublishableKey: supabasePublishableKey,
      supabaseSecretKey: supabaseSecretKey,
      brevoApiKey: brevoApiKey,
      brevoSenderEmail: brevoSenderEmail,
      brevoSenderName: brevoSenderName,
      turnstileSecretKey: turnstileSecretKey,
      turnstileExpectedHostname: turnstileExpectedHostname,
      maptilerApiKey: maptilerApiKey,
      maptilerStyleUrl: maptilerStyleUrl,
      otpHashPepper: otpHashPepper,
      staticWebBuildDir:
          readVar('STATIC_WEB_BUILD_DIR').isEmpty
              ? null
              : readVar('STATIC_WEB_BUILD_DIR'),
    );
  }

  static void _parseDotEnvFile(File file, Map<String, String> target) {
    try {
      for (final rawLine in file.readAsLinesSync()) {
        final line = rawLine.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        final idx = line.indexOf('=');
        if (idx <= 0) continue;
        final key = line.substring(0, idx).trim();
        var value = line.substring(idx + 1).trim();
        if (value.length >= 2 &&
            ((value.startsWith('"') && value.endsWith('"')) ||
                (value.startsWith("'") && value.endsWith("'")))) {
          value = value.substring(1, value.length - 1);
        }
        if (key.isNotEmpty && value.isNotEmpty) {
          target[key] = value;
        }
      }
    } catch (_) {}
  }
}
