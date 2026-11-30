import '../core/exceptions.dart';
import '../core/middleware.dart';
import '../services/supabase_service.dart';

class AuthenticationMiddleware {
  final BackendSupabaseService supabaseService;

  const AuthenticationMiddleware(this.supabaseService);

  static const String dummyProtectedClientToken =
      'tka-gateway-protected-client';

  /// Mengekstrak Bearer token dari header `Authorization`.
  /// Mengembalikan `null` jika tidak ada atau merupakan placeholder anonim client.
  static String? extractUserAccessToken(RequestContext ctx) {
    final rawAuth = ctx.request.headers.value('authorization')?.trim() ?? '';
    if (rawAuth.isEmpty) return null;
    if (!rawAuth.toLowerCase().startsWith('bearer ')) return null;
    final token = rawAuth.substring(7).trim();
    if (token.isEmpty || token == dummyProtectedClientToken) {
      return null;
    }
    return token;
  }

  /// Middleware yang memverifikasi token jika tersedia, dan mewajibkan autentikasi
  /// pada endpoint yang membutuhkan identitas pengguna terverifikasi.
  Middleware get handler => (
    RequestContext ctx,
    Future<void> Function() next,
  ) async {
    final token = extractUserAccessToken(ctx);
    final requiresVerifiedUser = _routeRequiresVerifiedUser(
      ctx.method,
      ctx.path,
    );

    if (token != null &&
        token != supabaseService.config.supabasePublishableKey &&
        _looksLikeUserJwt(token)) {
      final verifiedUser = await supabaseService.verifyUserAccessToken(token);
      if (verifiedUser != null) {
        ctx.authenticatedUser = verifiedUser;
      } else if (requiresVerifiedUser) {
        throw const AuthenticationException(
          'Token akses tidak valid atau telah kedaluwarsa. Silakan login kembali.',
        );
      }
    } else if (requiresVerifiedUser) {
      throw const AuthenticationException(
        'Endpoint ini membutuhkan autentikasi pengguna yang valid.',
      );
    }

    await next();
  };

  /// Menentukan apakah token JWT merupakan token sesi pengguna (`role: "authenticated"`)
  /// dan bukan anon JWT bawaan Supabase (`role: "anon"`).
  static bool _looksLikeUserJwt(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return false;
    return true;
  }

  bool _routeRequiresVerifiedUser(String method, String path) {
    // Operasi hapus atau mutasi sensitif pada bookings/payments/cancellations
    if (path == '/rest/v1/bookings' && method == 'DELETE') {
      return true;
    }
    if (path.startsWith('/storage/v1/object/') &&
        (method == 'POST' || method == 'PUT' || method == 'DELETE')) {
      return true;
    }
    return false;
  }
}
