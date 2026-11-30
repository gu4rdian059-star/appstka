import 'dart:io';

import '../../config/app_config.dart';
import '../../core/exceptions.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../services/supabase_service.dart';

class AuthModule {
  final AppConfig config;
  final BackendSupabaseService supabaseService;

  const AuthModule({required this.config, required this.supabaseService});

  static const Set<String> _allowedAuthPaths = {
    '/auth/v1/signup',
    '/auth/v1/token',
    '/auth/v1/user',
    '/auth/v1/authorize',
    '/auth/v1/callback',
    '/auth/v1/logout',
    '/auth/v1/recover',
    '/auth/v1/otp',
    '/auth/v1/verify',
  };

  void registerRoutes(BackendRouter router) {
    router.addExact(['GET'], '/auth/v1/authorize', handleOAuthAuthorize);
    router.addExact(['GET', 'POST'], '/auth/v1/callback', handleOAuthCallback);
    router.addExact(['POST'], '/auth/v1/signup', handleAuthProxy);
    router.addExact(['POST'], '/auth/v1/token', handleAuthProxy);
    router.addExact(['GET', 'PUT'], '/auth/v1/user', handleAuthProxy);
    router.addExact(['POST'], '/auth/v1/logout', handleAuthProxy);
    router.addExact(['POST'], '/auth/v1/recover', handleAuthProxy);
    router.addPrefix(['GET', 'POST', 'PUT'], '/auth/v1/', handleAuthProxy);
  }

  /// Menangani inisiasi OAuth (`/auth/v1/authorize`) dan mempertahankan PKCE parameters
  /// (`provider`, `redirect_to`, `code_challenge`, `code_challenge_method`, `scopes`).
  Future<void> handleOAuthAuthorize(RequestContext ctx) async {
    final query = ctx.uri.hasQuery ? '?${ctx.uri.query}' : '';
    final targetLocation = '${config.supabaseUrl}/auth/v1/authorize$query';

    ctx.response.statusCode = HttpStatus.found; // 302 Redirect
    ctx.response.headers.set(HttpHeaders.locationHeader, targetLocation);
    ctx.response.headers.set('X-Request-Id', ctx.requestId);
    await ctx.response.close();
  }

  /// Menangani callback OAuth (`/auth/v1/callback`) dari provider seperti Google OAuth.
  Future<void> handleOAuthCallback(RequestContext ctx) async {
    final upstreamRes = await supabaseService.forwardUserScopedRequest(
      ctx: ctx,
    );

    // Jika Supabase Auth mengembalikan redirect 302/303 ke aplikasi Flutter, teruskan Location
    if (upstreamRes.statusCode >= 300 && upstreamRes.statusCode < 400) {
      final location =
          upstreamRes.headers['location'] ?? upstreamRes.headers['Location'];
      ctx.response.statusCode = upstreamRes.statusCode;
      if (location != null && location.isNotEmpty) {
        ctx.response.headers.set(HttpHeaders.locationHeader, location);
      }
      await ctx.response.close();
      return;
    }

    await ApiResponse.sendBytes(
      ctx.response,
      statusCode: upstreamRes.statusCode,
      bytes: upstreamRes.bodyBytes,
      contentType: ContentType.parse(upstreamRes.contentType),
      requestId: ctx.requestId,
      extraHeaders: upstreamRes.headers,
    );
  }

  /// Meneruskan request autentikasi standar ke Supabase Auth menggunakan Publishable Key.
  /// Memblokir semua akses ke `/auth/v1/admin/*` dari client!
  Future<void> handleAuthProxy(RequestContext ctx) async {
    if (ctx.path.startsWith('/auth/v1/admin')) {
      throw const AuthorizationException(
        'Akses langsung ke endpoint Supabase Auth Admin dilarang.',
      );
    }

    if (!_allowedAuthPaths.contains(ctx.path)) {
      throw ValidationException(
        'Endpoint autentikasi ${ctx.path} tidak didukung.',
        errorCode: 'AUTH_ENDPOINT_NOT_ALLOWED',
        statusCode: HttpStatus.notFound,
      );
    }

    final upstreamRes = await supabaseService.forwardUserScopedRequest(
      ctx: ctx,
    );
    await ApiResponse.sendBytes(
      ctx.response,
      statusCode: upstreamRes.statusCode,
      bytes: upstreamRes.bodyBytes,
      contentType: ContentType.parse(upstreamRes.contentType),
      requestId: ctx.requestId,
      extraHeaders: upstreamRes.headers,
    );
  }
}
