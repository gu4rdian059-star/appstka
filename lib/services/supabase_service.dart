import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_env.dart';
import 'auth_service.dart';
import 'session_service.dart';

class SupabaseService {
  static bool _initialized = false;
  static const String _prefPendingGoogleOAuth = 'tka_pending_google_oauth';

  /// Jika aplikasi baru saja dimuat ulang dari redirect Google OAuth (?code=...),
  /// field ini berisi nama user Google agar aplikasi langsung membuka Beranda (DashboardScreen)
  /// tanpa terpental kembali ke SplashScreen / OnboardingScreen.
  static String? initialOAuthUserName;

  /// Menyimpan apakah URL awal saat aplikasi dibuka mengandung parameter callback OAuth (?code=...)
  static bool launchedFromOAuthCallback = false;

  /// URL proyek Supabase (dibaca dari .env via AppEnv)
  static String get supabaseUrl => AppEnv.supabaseUrl;

  /// Kunci Anon / Publishable Key (dibaca dari .env via AppEnv)
  static String get supabaseAnonKey => AppEnv.supabaseAnonKey;

  static bool get isInitialized => _initialized;

  static Future<void> setPendingGoogleOAuth(bool pending) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefPendingGoogleOAuth, pending);
    } catch (_) {}
  }

  static Future<bool> consumePendingGoogleOAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = prefs.getBool(_prefPendingGoogleOAuth) ?? false;
      if (val) {
        await prefs.remove(_prefPendingGoogleOAuth);
      }
      return val;
    } catch (_) {
      return false;
    }
  }

  /// Memeriksa apakah TKA Secure API Gateway (`http://localhost:8787`) sedang aktif.
  /// Pada Web, aplikasi WAJIB melewati Secure API Gateway agar URL asli `https://*.supabase.co`
  /// tidak pernah terekspos ke publik di tab Network DevTools browser.
  static Future<bool> _probeGatewayHealth(String gatewayUrl) async {
    try {
      final resp = await http
          .get(
            Uri.parse('$gatewayUrl/health'),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(const Duration(milliseconds: 1500));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map &&
            decoded['gateway'] == 'TKA Secure API Gateway') {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  /// Inisialisasi Supabase saat aplikasi Flutter pertama kali dibuka
  /// sekaligus menangani callback OAuth Google (`?code=...` atau `#access_token=...`).
  static Future<void> initialize() async {
    if (_initialized) return;

    await AppEnv.load();

    // Pada Web, cek status Secure API Gateway (:8787), namun JANGAN PERNAH fallback
    // ke URL publik `https://*.supabase.co` agar URL Supabase tidak bocor di tab Network browser!
    if (kIsWeb) {
      final gatewayUp = await _probeGatewayHealth(AppEnv.apiGatewayUrl);
      AppEnv.setGatewayReachable(gatewayUp);
      if (!gatewayUp) {
        debugPrint(
          '⚠️ TKA Secure API Gateway (${AppEnv.apiGatewayUrl}) belum menyala di perangkat ini! '
          'Jalankan "dart run tool/run_dev.dart" atau ".\\run_tka.bat" (atau tekan F5 di VS Code) '
          'agar Gateway otomatis aktif dan URL Supabase tetap tersembunyi (tidak ke public).',
        );
      }
    }

    if (supabaseAnonKey == 'TEMPEL_ANON_KEY_DI_SINI' ||
        supabaseAnonKey.isEmpty) {
      debugPrint(
        '⚠️ Supabase Anon Key belum diisi di .env. '
        'Aplikasi berjalan dengan mode fallback lokal.',
      );
      return;
    }

    // PENTING: Ambil Uri.base SEBELUM Supabase.initialize() dipanggil!
    // Karena pada Flutter Web, Supabase.initialize() otomatis memanggil
    // clearAuthUrlParameters() yang menghapus `?code=...` dari address bar browser.
    final initialUri = Uri.base;
    final hasOAuthCodeBeforeInit =
        initialUri.queryParameters.containsKey('code') ||
        initialUri.fragment.contains('access_token=') ||
        initialUri.queryParameters.containsKey('access_token');
    launchedFromOAuthCallback = hasOAuthCodeBeforeInit;

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseAnonKey,
        debug: false,
      );
      _initialized = true;
      debugPrint('✅ Supabase berhasil terhubung: $supabaseUrl');

      final hadPendingOAuth = await consumePendingGoogleOAuth();

      // Jika di URL awal ada ?code=... namun sesi belum tertukar otomatis, tukar secara eksplisit
      if (hasOAuthCodeBeforeInit && client.auth.currentUser == null) {
        try {
          debugPrint(
            '🔄 Menukar kode OAuth Google dari URL awal: $initialUri',
          );
          await client.auth.getSessionFromUrl(initialUri);
        } catch (e) {
          debugPrint('ℹ️ Catatan getSessionFromUrl saat startup: $e');
        }
      }

      final currentUser = client.auth.currentUser;
      final isGoogleProvider =
          currentUser?.appMetadata['provider']?.toString() == 'google';

      if (currentUser != null &&
          (hasOAuthCodeBeforeInit || hadPendingOAuth || isGoogleProvider)) {
        await AuthService.syncGoogleUserSession(currentUser);
        initialOAuthUserName = await SessionService.getUserName();
        debugPrint(
          '✅ Redirect Google OAuth berhasil! Langsung membuka Beranda untuk: $initialOAuthUserName',
        );
      }
    } catch (e) {
      debugPrint('❌ Gagal inisialisasi Supabase: $e');
    }
  }

  /// Instance Supabase client untuk query data, auth, realtime, dll
  static SupabaseClient get client => Supabase.instance.client;
}
