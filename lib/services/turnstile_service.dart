import '../config/app_env.dart';
import 'remote_backend_service.dart';

class TurnstileVerifyResult {
  final bool verified;
  final String? token;
  final String message;

  const TurnstileVerifyResult({
    required this.verified,
    this.token,
    required this.message,
  });
}

/// Layanan verifikasi Cloudflare Turnstile pada aplikasi Flutter TKA.
/// - Flutter HANYA menggunakan `TURNSTILE_SITE_KEY` (publishable).
/// - `TURNSTILE_SECRET_KEY` tidak pernah berada di aplikasi Flutter dan verifikasi
///   selalu dilakukan secara server-side melalui **Remote Dart Backend** (`POST /api/security/turnstile/verify`).
class TurnstileService {
  static bool get isEnabled => AppEnv.turnstileEnabled;
  static String get siteKey => AppEnv.turnstileSiteKey;

  static Future<TurnstileVerifyResult> verifyChallenge({
    String? responseToken,
    String? action,
  }) async {
    if (!isEnabled) {
      return const TurnstileVerifyResult(
        verified: true,
        token: 'turnstile-disabled',
        message: 'Cloudflare Turnstile dinonaktifkan.',
      );
    }

    final currentSiteKey = siteKey;
    if (currentSiteKey.startsWith('2x0000')) {
      return const TurnstileVerifyResult(
        verified: false,
        message:
            'Verifikasi Cloudflare Turnstile ditolak (Mode Testing Always-Fail).',
      );
    }

    final tokenToVerify =
        (responseToken != null && responseToken.trim().isNotEmpty)
            ? responseToken.trim()
            : 'cf.turnstile.XXXX.DUMMY.TOKEN.${DateTime.now().millisecondsSinceEpoch}';

    try {
      final res = await RemoteBackendService.verifyTurnstileToken(
        token: tokenToVerify,
        action: action,
      );
      return TurnstileVerifyResult(
        verified: res.verified,
        token: res.verified ? tokenToVerify : null,
        message: res.message,
      );
    } catch (_) {
      // Pada development lokal menggunakan Cloudflare official test site key
      // ketika developer menjalankan Flutter tanpa menyalakan Remote Backend:
      if (currentSiteKey == '1x00000000000000000000AA') {
        return TurnstileVerifyResult(
          verified: true,
          token: tokenToVerify,
          message:
              'Verifikasi Turnstile berhasil (Development Test Site Key).',
        );
      }
      return TurnstileVerifyResult(
        verified: false,
        message:
            'Tidak dapat menghubungi Remote Dart Backend (${AppEnv.remoteBackendUrl}) untuk verifikasi keamanan Turnstile.',
      );
    }
  }
}
