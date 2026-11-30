import '../core/exceptions.dart';
import '../core/middleware.dart';

class _SlidingWindowCounter {
  final List<DateTime> timestamps = [];

  int countAndRecord(DateTime now, Duration window, int limit) {
    final cutoff = now.subtract(window);
    timestamps.removeWhere((t) => t.isBefore(cutoff));
    if (timestamps.length >= limit) {
      return timestamps.length;
    }
    timestamps.add(now);
    return timestamps.length - 1;
  }
}

class RateLimitMiddleware {
  final int authLimitPerMinute;
  final int passwordResetLimitPerMinute;
  final int emailLimitPerMinute;
  final int turnstileLimitPerMinute;
  final int dataApiLimitPerMinute;

  final Map<String, _SlidingWindowCounter> _counters = {};
  DateTime _lastCleanup = DateTime.now();

  RateLimitMiddleware({
    this.authLimitPerMinute = 40,
    this.passwordResetLimitPerMinute = 10,
    this.emailLimitPerMinute = 15,
    this.turnstileLimitPerMinute = 30,
    this.dataApiLimitPerMinute = 300,
  });

  Middleware get handler => (
    RequestContext ctx,
    Future<void> Function() next,
  ) async {
    final path = ctx.path;
    if (path == '/health' || path == '/api/health') {
      await next();
      return;
    }

    final now = DateTime.now();
    _cleanupIfNeeded(now);

    final (:category, :limit) = _classifyRoute(path);
    final bucketKey = '${ctx.clientIp}:$category';
    final counter = _counters.putIfAbsent(
      bucketKey,
      () => _SlidingWindowCounter(),
    );

    final currentCount = counter.countAndRecord(
      now,
      const Duration(minutes: 1),
      limit,
    );

    ctx.response.headers.set('X-RateLimit-Limit', limit.toString());
    final remaining = (limit - currentCount - 1).clamp(0, limit);
    ctx.response.headers.set('X-RateLimit-Remaining', remaining.toString());

    if (currentCount >= limit) {
      ctx.response.headers.set('Retry-After', '60');
      throw const RateLimitException(
        message:
            'Batas frekuensi permintaan untuk kategori layanan ini telah tercapai. '
            'Silakan tunggu 60 detik sebelum mencoba kembali.',
        retryAfterSeconds: 60,
      );
    }

    await next();
  };

  /// Memeriksa rate limit khusus berbasis identifier (misalnya per alamat email pada OTP).
  void checkIdentifierLimit({
    required String category,
    required String identifier,
    required int limit,
    required Duration window,
    String? customMessage,
  }) {
    final now = DateTime.now();
    final key = 'id:$category:${identifier.toLowerCase().trim()}';
    final counter = _counters.putIfAbsent(key, () => _SlidingWindowCounter());
    final count = counter.countAndRecord(now, window, limit);
    if (count >= limit) {
      throw RateLimitException(
        message:
            customMessage ??
            'Permintaan untuk akun ini terlalu sering. Silakan tunggu beberapa saat.',
        retryAfterSeconds: window.inSeconds,
      );
    }
  }

  ({String category, int limit}) _classifyRoute(String path) {
    if (path.startsWith('/api/auth/password-reset') ||
        path.startsWith('/auth/v1/password-reset')) {
      return (category: 'password_reset', limit: passwordResetLimitPerMinute);
    }
    if (path.startsWith('/auth/v1/')) {
      return (category: 'auth', limit: authLimitPerMinute);
    }
    if (path.startsWith('/brevo/') || path.startsWith('/api/notifications/')) {
      return (category: 'email', limit: emailLimitPerMinute);
    }
    if (path.startsWith('/api/security/turnstile') ||
        path.startsWith('/turnstile/')) {
      return (category: 'turnstile', limit: turnstileLimitPerMinute);
    }
    return (category: 'data_api', limit: dataApiLimitPerMinute);
  }

  void _cleanupIfNeeded(DateTime now) {
    if (now.difference(_lastCleanup).inMinutes < 3) return;
    _lastCleanup = now;
    final cutoff = now.subtract(const Duration(minutes: 5));
    _counters.removeWhere((_, counter) {
      counter.timestamps.removeWhere((t) => t.isBefore(cutoff));
      return counter.timestamps.isEmpty;
    });
  }
}
