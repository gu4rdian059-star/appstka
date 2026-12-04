import 'dart:io';

import 'package:http/http.dart' as http;

import 'config/app_config.dart';
import 'core/exceptions.dart';
import 'core/logger.dart';
import 'core/middleware.dart';
import 'core/response.dart';
import 'core/router.dart';
import 'middleware/authentication_middleware.dart';
import 'middleware/rate_limit_middleware.dart';
import 'middleware/request_validation.dart';
import 'middleware/security_middleware.dart';
import 'modules/auth/auth_module.dart';
import 'modules/brevo/brevo_module.dart';
import 'modules/database/database_module.dart';
import 'modules/health/health_module.dart';
import 'modules/maps/maps_module.dart';
import 'modules/password_reset/password_reset_module.dart';
import 'modules/storage/storage_module.dart';
import 'modules/turnstile/turnstile_module.dart';
import 'modules/weather/weather_module.dart';
import 'services/brevo_service.dart';
import 'services/cache_service.dart';
import 'services/supabase_service.dart';
import 'services/turnstile_service.dart';
import 'utils/security_utils.dart';

export 'config/app_config.dart';
export 'core/exceptions.dart';
export 'core/logger.dart';
export 'core/middleware.dart';
export 'core/response.dart';
export 'core/router.dart';
export 'middleware/authentication_middleware.dart';
export 'middleware/rate_limit_middleware.dart';
export 'middleware/request_validation.dart';
export 'middleware/security_middleware.dart';
export 'modules/auth/auth_module.dart';
export 'modules/brevo/brevo_module.dart';
export 'modules/brevo/email_templates.dart';
export 'modules/database/database_module.dart';
export 'modules/health/health_module.dart';
export 'modules/maps/maps_module.dart';
export 'modules/password_reset/password_reset_module.dart';
export 'modules/storage/storage_module.dart';
export 'modules/turnstile/turnstile_module.dart';
export 'modules/weather/weather_module.dart';
export 'services/brevo_service.dart';
export 'services/cache_service.dart';
export 'services/supabase_service.dart';
export 'services/turnstile_service.dart';
export 'utils/security_utils.dart';
export 'utils/validators.dart';

class TkaRemoteBackendServer {
  final AppConfig config;
  final SafeLogger logger;
  final PublicCacheService cacheService;
  final BackendSupabaseService supabaseService;
  final BackendBrevoService brevoService;
  final BackendTurnstileService turnstileService;
  final RateLimitMiddleware rateLimitMiddleware;
  final RequestValidationMiddleware requestValidationMiddleware;
  final PasswordResetModule passwordResetModule;
  final http.Client? _httpClient;

  late final BackendRouter _router;
  late final MiddlewarePipeline _pipeline;
  HttpServer? _httpServer;

  TkaRemoteBackendServer({
    required this.config,
    SafeLogger? logger,
    PublicCacheService? cacheService,
    http.Client? httpClient,
    RateLimitMiddleware? rateLimitMiddleware,
    RequestValidationMiddleware? requestValidationMiddleware,
    bool Function(String email)? customUserExistsResolver,
    Future<bool> Function(String email, String newPassword)?
    customPasswordUpdater,
    void Function(String email, String otp)? onOtpGeneratedForTest,
  }) : logger = logger ?? const SafeLogger(),
       cacheService = cacheService ?? PublicCacheService(),
       _httpClient = httpClient,
       rateLimitMiddleware = rateLimitMiddleware ?? RateLimitMiddleware(),
       requestValidationMiddleware =
           requestValidationMiddleware ?? const RequestValidationMiddleware(),
       supabaseService = BackendSupabaseService(
         config: config,
         logger: logger ?? const SafeLogger(),
         httpClient: httpClient,
       ),
       brevoService = BackendBrevoService(
         config: config,
         logger: logger ?? const SafeLogger(),
         httpClient: httpClient,
       ),
       turnstileService = BackendTurnstileService(
         config: config,
         logger: logger ?? const SafeLogger(),
         httpClient: httpClient,
       ),
       passwordResetModule = PasswordResetModule(
         config: config,
         supabaseService: BackendSupabaseService(
           config: config,
           logger: logger ?? const SafeLogger(),
           httpClient: httpClient,
         ),
         brevoService: BackendBrevoService(
           config: config,
           logger: logger ?? const SafeLogger(),
           httpClient: httpClient,
         ),
         rateLimiter: rateLimitMiddleware ?? RateLimitMiddleware(),
         logger: logger ?? const SafeLogger(),
         customUserExistsResolver: customUserExistsResolver,
         customPasswordUpdater: customPasswordUpdater,
         onOtpGeneratedForTest: onOtpGeneratedForTest,
       ) {
    _router = BackendRouter();
    _registerAllModules();

    final securityMiddleware = SecurityMiddleware(config);
    final authMiddleware = AuthenticationMiddleware(supabaseService);

    _pipeline = MiddlewarePipeline([
      securityMiddleware.handler,
      this.rateLimitMiddleware.handler,
      this.requestValidationMiddleware.handler,
      authMiddleware.handler,
    ]);
  }

  int get port => _httpServer?.port ?? config.port;

  void _registerAllModules() {
    // 1. Health Module (/health, /api/health)
    HealthModule(
      config: config,
      supabaseService: supabaseService,
    ).registerRoutes(_router);

    // 2. Password Reset Module (Wajib didaftarkan sebelum prefix /auth/v1/)
    passwordResetModule.registerRoutes(_router);

    // 3. Supabase Auth & OAuth Module (/auth/v1/*)
    AuthModule(
      config: config,
      supabaseService: supabaseService,
    ).registerRoutes(_router);

    // 4. PostgREST Database Module (/rest/v1/*)
    DatabaseModule(
      config: config,
      supabaseService: supabaseService,
      cacheService: cacheService,
    ).registerRoutes(_router);

    // 5. Brevo Transactional Email Module (/brevo/v3/smtp/email, /api/notifications/email)
    BrevoModule(
      brevoService: brevoService,
      rateLimiter: rateLimitMiddleware,
    ).registerRoutes(_router);

    // 6. Cloudflare Turnstile Verification Module (/api/security/turnstile/verify, /turnstile/verify)
    TurnstileModule(turnstileService: turnstileService).registerRoutes(_router);

    // 7. MapTiler & MapLibre Indonesia Optimizer Module (/api/map/style.json, /maps/*)
    MapsModule(
      config: config,
      cacheService: cacheService,
    ).registerRoutes(_router);

    // 8. Supabase Storage & Realtime WebSocket Module (/storage/v1/*, /realtime/v1/*)
    StorageModule(
      config: config,
      supabaseService: supabaseService,
      logger: logger,
    ).registerRoutes(_router);

    // 9. Open-Meteo Station Weather Module (/api/weather)
    WeatherModule(
      cacheService: cacheService,
      logger: logger,
      httpClient: _httpClient,
    ).registerRoutes(_router);
  }

  Future<HttpServer> start({bool shared = true}) async {
    HttpServer server;
    if (config.host == '0.0.0.0' || config.host == '::') {
      try {
        // Dual-stack binding agar baik IPv6 ([::1]) maupun IPv4 (127.0.0.1)
        // langsung merespons `http://localhost:8787` di Windows/Chrome tanpa timeout!
        server = await HttpServer.bind(
          InternetAddress.anyIPv6,
          config.port,
          shared: shared,
          v6Only: false,
        );
      } catch (_) {
        server = await HttpServer.bind(
          config.host,
          config.port,
          shared: shared,
        );
      }
    } else {
      server = await HttpServer.bind(
        config.host,
        config.port,
        shared: shared,
      );
    }
    _httpServer = server;
    server.autoCompress = true;

    server.listen(
      _handleIncomingRequest,
      onError: (Object error, StackTrace stackTrace) {
        logger.error(
          'Unhandled stream error pada HttpServer',
          errorCategory: 'HTTP_SERVER_STREAM_ERROR',
          context: {'error': error.toString()},
        );
      },
    );

    logger.info(
      'TKA Remote Dart Backend berjalan pada http://${server.address.host}:${server.port}',
      context: {'environment': config.environment.name, 'port': server.port},
    );
    return server;
  }

  Future<void> stop({bool force = false}) async {
    await _httpServer?.close(force: force);
    _httpServer = null;
  }

  Future<void> _handleIncomingRequest(HttpRequest request) async {
    final startedAt = DateTime.now().toUtc();
    final incomingReqId = request.headers.value('x-request-id')?.trim();
    final requestId =
        (incomingReqId != null &&
                incomingReqId.isNotEmpty &&
                incomingReqId.length <= 64)
            ? incomingReqId
            : 'tka-${SecurityUtils.generateSecureHexToken(8)}';

    final forwardedFor = request.headers.value('x-forwarded-for');
    final clientIp =
        (forwardedFor != null && forwardedFor.trim().isNotEmpty)
            ? forwardedFor.split(',').first.trim()
            : (request.connectionInfo?.remoteAddress.address ?? '127.0.0.1');

    final ctx = RequestContext(
      request: request,
      requestId: requestId,
      startedAt: startedAt,
      clientIp: clientIp,
    );

    String? errorCategory;

    try {
      await _pipeline.execute(ctx, _router.dispatch);
    } on BackendException catch (be) {
      errorCategory = be.errorCode;
      try {
        await ApiResponse.sendError(
          request.response,
          statusCode: be.statusCode,
          errorCode: be.errorCode,
          message: be.message,
          requestId: requestId,
        );
      } catch (_) {}
    } catch (e) {
      errorCategory = 'INTERNAL_SERVER_ERROR';
      logger.error(
        'Internal server error saat memproses request',
        errorCategory: errorCategory,
        context: {
          'request_id': requestId,
          'method': ctx.method,
          'path': ctx.path,
          'error': e.toString(),
        },
      );
      try {
        await ApiResponse.sendError(
          request.response,
          statusCode: HttpStatus.internalServerError,
          errorCode: 'INTERNAL_SERVER_ERROR',
          message: 'Terjadi kesalahan internal pada server. Silakan coba lagi.',
          requestId: requestId,
        );
      } catch (_) {}
    } finally {
      final durationMs =
          DateTime.now().toUtc().difference(startedAt).inMilliseconds;
      logger.logRequest(
        requestId: requestId,
        method: ctx.method,
        endpoint: ctx.path,
        statusCode: request.response.statusCode,
        durationMs: durationMs,
        clientIp: clientIp,
        errorCategory: errorCategory,
      );
    }
  }
}
