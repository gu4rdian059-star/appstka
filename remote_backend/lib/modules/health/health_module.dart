import '../../config/app_config.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../services/supabase_service.dart';

class HealthModule {
  final AppConfig config;
  final BackendSupabaseService supabaseService;
  final DateTime startedAt = DateTime.now().toUtc();

  HealthModule({required this.config, required this.supabaseService});

  void registerRoutes(BackendRouter router) {
    router.addExact(['GET'], '/health', handleLiveness);
    router.addExact(['GET'], '/api/health', handleReadiness);
  }

  /// Liveness Check (`GET /health`): Cepat dan ringan tanpa membocorkan informasi internal.
  Future<void> handleLiveness(RequestContext ctx) async {
    final uptimeSeconds =
        DateTime.now().toUtc().difference(startedAt).inSeconds;
    await ApiResponse.sendJson(
      ctx.response,
      statusCode: 200,
      requestId: ctx.requestId,
      body: {
        'status': 'ok',
        'check': 'liveness',
        'service': 'tka-remote-dart-backend',
        'environment': config.environment.name,
        'upstream_configured': config.supabaseUrl.isNotEmpty,
        'uptime_seconds': uptimeSeconds,
        'features': [
          'auth-proxy',
          'postgrest-allowlist-rls',
          'password-reset-hmac-otp',
          'brevo-templated-email',
          'turnstile-siteverify',
          'maptiler-indonesia-optimizer',
          'storage-realtime-proxy',
        ],
      },
    );
  }

  /// Readiness Check (`GET /api/health`): Memeriksa kesiapan dependensi server secara aman.
  Future<void> handleReadiness(RequestContext ctx) async {
    final checkUpstream = ctx.uri.queryParameters['deep'] == 'true';
    var upstreamReady = true;
    if (checkUpstream) {
      upstreamReady = await supabaseService.checkReadiness();
    }

    final isReady =
        config.supabaseUrl.isNotEmpty &&
        config.supabasePublishableKey.isNotEmpty &&
        config.supabaseSecretKey.isNotEmpty &&
        upstreamReady;

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: isReady ? 200 : 503,
      requestId: ctx.requestId,
      body: {
        'status': isReady ? 'ready' : 'degraded',
        'check': 'readiness',
        'service': 'tka-remote-dart-backend',
        'environment': config.environment.name,
        'dependencies': {
          'supabase_configured': config.supabaseUrl.isNotEmpty,
          'brevo_configured': config.brevoApiKey.isNotEmpty,
          'turnstile_configured': config.turnstileSecretKey.isNotEmpty,
          if (checkUpstream) 'supabase_reachable': upstreamReady,
        },
      },
    );
  }
}
