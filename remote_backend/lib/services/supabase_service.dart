import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../core/logger.dart';
import '../core/middleware.dart';
import '../middleware/authentication_middleware.dart';
import '../utils/security_utils.dart';

class UpstreamResponseData {
  final int statusCode;
  final Uint8List bodyBytes;
  final Map<String, String> headers;
  final String contentType;

  const UpstreamResponseData({
    required this.statusCode,
    required this.bodyBytes,
    required this.headers,
    required this.contentType,
  });
}

class _CachedTokenVerification {
  final AuthenticatedUser user;
  final DateTime expiresAt;

  const _CachedTokenVerification({required this.user, required this.expiresAt});
}

class BackendSupabaseService {
  final AppConfig config;
  final SafeLogger logger;
  final http.Client _httpClient;

  final Map<String, _CachedTokenVerification> _tokenCache = {};

  BackendSupabaseService({
    required this.config,
    required this.logger,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  static const List<String> _forwardableRequestHeaders = [
    'content-type',
    'prefer',
    'accept',
    'accept-profile',
    'content-profile',
    'range',
    'x-client-info',
    'x-supabase-api-version',
    'x-upsert',
    'cache-control',
  ];

  static const Set<String> _hopByHopResponseHeaders = {
    'transfer-encoding',
    'connection',
    'keep-alive',
    'content-encoding',
    'content-length',
    'access-control-allow-origin',
    'access-control-allow-methods',
    'access-control-allow-headers',
    'access-control-allow-credentials',
  };

  /// Memvalidasi access token JWT pengguna langsung ke Supabase Auth (`GET /auth/v1/user`).
  Future<AuthenticatedUser?> verifyUserAccessToken(String accessToken) async {
    final cleanToken = accessToken.trim();
    if (cleanToken.isEmpty ||
        cleanToken == AuthenticationMiddleware.dummyProtectedClientToken ||
        cleanToken == config.supabasePublishableKey) {
      return null;
    }

    final tokenHash = SecurityUtils.sha256Hex(cleanToken);
    final now = DateTime.now();
    final cached = _tokenCache[tokenHash];
    if (cached != null && now.isBefore(cached.expiresAt)) {
      return cached.user;
    }

    try {
      final uri = Uri.parse('${config.supabaseUrl}/auth/v1/user');
      final response = await _httpClient
          .get(
            uri,
            headers: {
              'apikey': config.supabasePublishableKey,
              'Authorization': 'Bearer $cleanToken',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        _tokenCache.remove(tokenHash);
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final id = decoded['id']?.toString() ?? '';
      final email = decoded['email']?.toString().toLowerCase().trim() ?? '';
      final role = decoded['role']?.toString() ?? 'authenticated';
      if (id.isEmpty) return null;

      final user = AuthenticatedUser(
        id: id,
        email: email,
        role: role,
        rawAccessToken: cleanToken,
      );
      _tokenCache[tokenHash] = _CachedTokenVerification(
        user: user,
        expiresAt: now.add(const Duration(seconds: 30)),
      );
      return user;
    } catch (e) {
      logger.warn(
        'Gagal memverifikasi user access token ke Supabase Auth',
        context: {'error': e.toString()},
      );
      return null;
    }
  }

  /// Meneruskan request milik pengguna ke Supabase dengan mempertahankan Authorization user
  /// dan SELALU menggunakan `SUPABASE_PUBLISHABLE_KEY` agar Row-Level Security (RLS) tetap bekerja.
  /// TIDAK PERNAH menyuntikkan Service Role / Secret Key pada request ini!
  Future<UpstreamResponseData> forwardUserScopedRequest({
    required RequestContext ctx,
    String? overridePathAndQuery,
    Uint8List? overrideBodyBytes,
  }) async {
    final targetPathAndQuery =
        overridePathAndQuery ??
        '${ctx.path}${ctx.uri.hasQuery ? '?${ctx.uri.query}' : ''}';
    final targetUri = Uri.parse('${config.supabaseUrl}$targetPathAndQuery');

    final userToken = AuthenticationMiddleware.extractUserAccessToken(ctx);
    final effectiveBearer =
        (userToken != null && userToken.isNotEmpty)
            ? userToken
            : config.supabasePublishableKey;

    final headers = <String, String>{
      // PENTING: Selalu gunakan Publishable Key agar RLS tidak pernah ter-bypass
      'apikey': config.supabasePublishableKey,
      'Authorization': 'Bearer $effectiveBearer',
    };

    for (final hName in _forwardableRequestHeaders) {
      final val = ctx.request.headers.value(hName);
      if (val != null && val.isNotEmpty) {
        headers[hName] = val;
      }
    }

    final bodyBytes = overrideBodyBytes ?? ctx.rawBodyBytes;
    final request = http.Request(ctx.method, targetUri);
    request.followRedirects = false;
    if (bodyBytes.isNotEmpty && ctx.method != 'GET' && ctx.method != 'HEAD') {
      request.bodyBytes = bodyBytes;
    }
    request.headers.addAll(headers);

    final streamed = await _httpClient
        .send(request)
        .timeout(const Duration(seconds: 15));
    final responseBytes = await streamed.stream.toBytes();

    final responseHeaders = <String, String>{};
    streamed.headers.forEach((k, v) {
      if (!_hopByHopResponseHeaders.contains(k.toLowerCase())) {
        responseHeaders[k] = v;
      }
    });

    final contentType =
        streamed.headers['content-type'] ?? 'application/json; charset=utf-8';

    return UpstreamResponseData(
      statusCode: streamed.statusCode,
      bodyBytes: responseBytes,
      headers: responseHeaders,
      contentType: contentType,
    );
  }

  /// Operasi Server-Side Tepercaya: Mencari user terdaftar berdasarkan email
  /// di `public.users` atau Supabase Auth Admin API.
  Future<({bool exists, String? userId, String? fullName})>
  findRegisteredUserByEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) {
      return (exists: false, userId: null, fullName: null);
    }
    if (config.supabaseSecretKey.isEmpty) {
      logger.warn(
        'findRegisteredUserByEmail dilewati karena SUPABASE_SECRET_KEY belum dikonfigurasi di .env.',
        context: const {'category': 'SUPABASE_SECRET_MISSING'},
      );
      return (exists: false, userId: null, fullName: null);
    }

    // 1. Cek di tabel public.users
    try {
      final uri = Uri.parse(
        '${config.supabaseUrl}/rest/v1/users?select=id,email,full_name&email=eq.${Uri.encodeQueryComponent(cleanEmail)}&limit=1',
      );
      final res = await _httpClient
          .get(
            uri,
            headers: {
              'apikey': config.supabaseSecretKey,
              'Authorization': 'Bearer ${config.supabaseSecretKey}',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
          final row = decoded.first as Map;
          return (
            exists: true,
            userId: row['id']?.toString(),
            fullName: row['full_name']?.toString(),
          );
        }
      }
    } catch (_) {}

    // 2. Cek di Supabase Auth Admin API (/auth/v1/admin/users)
    try {
      final adminUri = Uri.parse(
        '${config.supabaseUrl}/auth/v1/admin/users?page=1&per_page=100',
      );
      final adminRes = await _httpClient
          .get(
            adminUri,
            headers: {
              'apikey': config.supabaseSecretKey,
              'Authorization': 'Bearer ${config.supabaseSecretKey}',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (adminRes.statusCode == 200) {
        final decoded = jsonDecode(adminRes.body);
        final usersList =
            decoded is Map
                ? (decoded['users'] as List?)
                : (decoded is List ? decoded : null);
        if (usersList != null) {
          for (final item in usersList) {
            if (item is Map) {
              final uEmail =
                  item['email']?.toString().trim().toLowerCase() ?? '';
              if (uEmail == cleanEmail) {
                final meta = item['user_metadata'];
                final fullName =
                    meta is Map
                        ? (meta['full_name'] ?? meta['name'])?.toString()
                        : null;
                return (
                  exists: true,
                  userId: item['id']?.toString(),
                  fullName: fullName,
                );
              }
            }
          }
        }
      }
    } catch (_) {}

    return (exists: false, userId: null, fullName: null);
  }

  /// Operasi Server-Side Tepercaya: Memperbarui password user di Supabase Auth
  /// HANYA setelah OTP dan reset_token terverifikasi secara kriptografis.
  Future<bool> adminUpdateUserPassword({
    required String email,
    String? userId,
    required String newPassword,
  }) async {
    if (config.supabaseSecretKey.isEmpty) {
      logger.warn(
        'adminUpdateUserPassword gagal karena SUPABASE_SECRET_KEY belum dikonfigurasi di .env.',
        context: const {'category': 'SUPABASE_SECRET_MISSING'},
      );
      return false;
    }
    final cleanEmail = email.trim().toLowerCase();
    var targetUserId = userId;

    if (targetUserId == null || targetUserId.isEmpty) {
      final lookup = await findRegisteredUserByEmail(cleanEmail);
      targetUserId = lookup.userId;
    }

    // 1. Prioritas Utama: Supabase Auth Admin API (PUT /auth/v1/admin/users/{id})
    if (targetUserId != null &&
        targetUserId.isNotEmpty &&
        !targetUserId.startsWith('usr-')) {
      try {
        final uri = Uri.parse(
          '${config.supabaseUrl}/auth/v1/admin/users/$targetUserId',
        );
        final res = await _httpClient
            .put(
              uri,
              headers: {
                'apikey': config.supabaseSecretKey,
                'Authorization': 'Bearer ${config.supabaseSecretKey}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({'password': newPassword}),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode >= 200 && res.statusCode < 300) {
          return true;
        }
      } catch (e) {
        logger.warn(
          'Admin API update password gagal, mencoba RPC service_role fallback',
          context: {'error': e.toString()},
        );
      }
    }

    // 2. Fallback Server-Side: Panggil RPC tka_reset_user_password dengan SUPABASE_SECRET_KEY (service_role)
    try {
      final rpcUri = Uri.parse(
        '${config.supabaseUrl}/rest/v1/rpc/tka_reset_user_password',
      );
      final rpcRes = await _httpClient
          .post(
            rpcUri,
            headers: {
              'apikey': config.supabaseSecretKey,
              'Authorization': 'Bearer ${config.supabaseSecretKey}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'p_email': cleanEmail,
              'p_new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (rpcRes.statusCode >= 200 && rpcRes.statusCode < 300) {
        final body = rpcRes.body.trim().toLowerCase();
        if (body == 'true') return true;
      }
    } catch (_) {}

    return false;
  }

  /// Pemeriksaan readiness koneksi ke Supabase upstream tanpa membocorkan detail internal.
  Future<bool> checkReadiness() async {
    try {
      final uri = Uri.parse(
        '${config.supabaseUrl}/rest/v1/stations?select=code&limit=1',
      );
      final res = await _httpClient
          .get(
            uri,
            headers: {
              'apikey': config.supabasePublishableKey,
              'Authorization': 'Bearer ${config.supabasePublishableKey}',
            },
          )
          .timeout(const Duration(seconds: 5));
      return res.statusCode >= 200 && res.statusCode < 500;
    } catch (_) {
      return false;
    }
  }
}
