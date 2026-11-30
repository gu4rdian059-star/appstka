import 'dart:io';

import '../config/app_config.dart';
import '../core/exceptions.dart';
import '../core/middleware.dart';
import '../utils/validators.dart';

class SecurityMiddleware {
  final AppConfig config;

  const SecurityMiddleware(this.config);

  static const Set<String> _allowedMethods = {
    'GET',
    'POST',
    'PUT',
    'PATCH',
    'DELETE',
    'OPTIONS',
    'HEAD',
  };

  Middleware get handler => (
    RequestContext ctx,
    Future<void> Function() next,
  ) async {
    final res = ctx.response;
    final req = ctx.request;

    // 1. Pasang Security Headers standar produksi
    res.headers.set('X-Request-Id', ctx.requestId);
    res.headers.set('X-Content-Type-Options', 'nosniff');
    res.headers.set('X-Frame-Options', 'DENY');
    res.headers.set('X-XSS-Protection', '0');
    res.headers.set('Referrer-Policy', 'strict-origin-when-cross-origin');
    res.headers.set(
      'Permissions-Policy',
      'geolocation=(self), camera=(), microphone=()',
    );
    if (config.isProduction) {
      res.headers.set(
        'Strict-Transport-Security',
        'max-age=31536000; includeSubDomains',
      );
    }

    // 2. Terapkan CORS Allowlist
    final origin = req.headers.value('origin')?.trim();
    if (origin != null && origin.isNotEmpty) {
      final isAllowed = _isOriginAllowed(origin);
      if (isAllowed) {
        res.headers.set('Access-Control-Allow-Origin', origin);
        res.headers.set('Vary', 'Origin');
        res.headers.set('Access-Control-Allow-Credentials', 'true');
      } else if (config.isProduction) {
        throw const AuthorizationException(
          'Origin request tidak terdaftar dalam ALLOWED_ORIGINS.',
        );
      }
    } else if (config.isDevelopment) {
      res.headers.set(
        'Access-Control-Allow-Origin',
        config.allowedOrigins.first,
      );
    }

    res.headers.set(
      'Access-Control-Allow-Methods',
      'GET, POST, PUT, PATCH, DELETE, OPTIONS',
    );
    res.headers.set(
      'Access-Control-Allow-Headers',
      'Authorization, apikey, Content-Type, Prefer, Range, X-Client-Info, '
          'X-Supabase-Api-Version, Accept-Profile, Content-Profile, x-upsert, '
          'cache-control, X-Idempotency-Key, X-Request-Id',
    );
    res.headers.set(
      'Access-Control-Expose-Headers',
      'Content-Range, Range-Unit, X-Total-Count, X-Supabase-Api-Version, '
          'X-Request-Id, X-TKA-Cache',
    );
    res.headers.set('Access-Control-Max-Age', '86400');

    // 3. Tangani CORS Preflight (OPTIONS)
    if (ctx.method == 'OPTIONS') {
      res.statusCode = HttpStatus.noContent;
      await res.close();
      return;
    }

    // 4. Validasi HTTP Method
    if (!_allowedMethods.contains(ctx.method)) {
      throw ValidationException(
        'HTTP method ${ctx.method} tidak didukung.',
        errorCode: 'METHOD_NOT_ALLOWED',
        statusCode: HttpStatus.methodNotAllowed,
      );
    }

    // 5. Deteksi Path Traversal & Karakter Null Byte
    if (Validators.hasPathTraversalOrMaliciousChars(ctx.path, ctx.uri.query)) {
      throw const ValidationException(
        'Path atau query mengandung karakter ilegal (path traversal terdeteksi).',
        errorCode: 'MALICIOUS_PATH_BLOCKED',
        statusCode: HttpStatus.badRequest,
      );
    }

    await next();
  };

  bool _isOriginAllowed(String origin) {
    if (config.allowedOrigins.contains(origin)) return true;
    if (config.isDevelopment) {
      final uri = Uri.tryParse(origin);
      if (uri != null && (uri.host == 'localhost' || uri.host == '127.0.0.1')) {
        return true;
      }
    }
    return false;
  }
}
