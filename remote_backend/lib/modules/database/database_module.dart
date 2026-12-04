import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../config/app_config.dart';
import '../../core/exceptions.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../services/cache_service.dart';
import '../../services/supabase_service.dart';
import '../../utils/validators.dart';

class DatabaseModule {
  final AppConfig config;
  final BackendSupabaseService supabaseService;
  final PublicCacheService cacheService;

  const DatabaseModule({
    required this.config,
    required this.supabaseService,
    required this.cacheService,
  });

  void registerRoutes(BackendRouter router) {
    router.addPrefix(
      ['GET', 'POST', 'PATCH', 'DELETE'],
      '/rest/v1/',
      handlePostgrestProxy,
    );
  }

  Future<void> handlePostgrestProxy(RequestContext ctx) async {
    // 1. Validasi Allowlist Tabel & HTTP Method
    final routeCheck = Validators.validatePostgrestRoute(
      path: ctx.path,
      method: ctx.method,
    );
    if (!routeCheck.allowed || routeCheck.tableName == null) {
      throw AuthorizationException(
        routeCheck.error ?? 'Akses ke tabel atau operasi ini ditolak.',
      );
    }

    final tableName = routeCheck.tableName!;

    // 2. Validasi keamanan Query Parameters
    final queryCheck = Validators.validatePostgrestQueryParams(ctx.uri);
    if (!queryCheck.valid) {
      throw ValidationException(
        queryCheck.error ?? 'Parameter query tidak valid.',
        errorCode: 'INVALID_QUERY_PARAMETER',
      );
    }

    // 3. Sanitasi kolom JSON body untuk operasi POST / PATCH terhadap allowlist kolom
    Uint8List? sanitizedBodyBytes;
    if ((ctx.method == 'POST' || ctx.method == 'PATCH') &&
        ctx.rawBodyBytes.isNotEmpty) {
      sanitizedBodyBytes = _sanitizeRequestBodyColumns(
        tableName: tableName,
        rawBytes: ctx.rawBodyBytes,
      );
    }

    // 4. Cek Public Cache khusus untuk GET `/rest/v1/stations` (5m) & `/rest/v1/train_schedules` (2m).
    // Data privat (`users`, `bookings`, `payments`, `cancellations`, `recent_searches`) TIDAK PERNAH di-cache!
    final publicCacheTtl =
        ctx.method == 'GET' ? PublicCacheService.ttlForPath(ctx.path) : null;

    if (publicCacheTtl != null) {
      final cacheKey = PublicCacheService.buildNormalizedKey(ctx.uri);
      final cachedHit = cacheService.get(cacheKey);
      if (cachedHit != null) {
        await ApiResponse.sendBytes(
          ctx.response,
          statusCode: cachedHit.statusCode,
          bytes: cachedHit.bodyBytes,
          contentType: ContentType.parse(cachedHit.contentType),
          requestId: ctx.requestId,
          extraHeaders: {...cachedHit.headers, 'X-TKA-Cache': 'HIT'},
        );
        return;
      }

      final coalesced = await cacheService.getOrFetch(cacheKey, () async {
        final upstream = await supabaseService.forwardUserScopedRequest(
          ctx: ctx,
        );
        if (upstream.statusCode != 200) return null;
        return CachedHttpResponse(
          statusCode: upstream.statusCode,
          bodyBytes: upstream.bodyBytes,
          contentType: upstream.contentType,
          headers: upstream.headers,
          expiresAt: DateTime.now().add(publicCacheTtl),
        );
      });

      if (coalesced != null) {
        await ApiResponse.sendBytes(
          ctx.response,
          statusCode: coalesced.statusCode,
          bytes: coalesced.bodyBytes,
          contentType: ContentType.parse(coalesced.contentType),
          requestId: ctx.requestId,
          extraHeaders: {...coalesced.headers, 'X-TKA-Cache': 'MISS'},
        );
        return;
      }
    }

    // 5. Teruskan request User-Scoped ke Supabase PostgREST (RLS tetap berlaku penuh)
    var upstreamRes = await supabaseService.forwardUserScopedRequest(
      ctx: ctx,
      overrideBodyBytes: sanitizedBodyBytes,
    );

    // 6. Smart Schema Auto-Strip: Jika PostgREST mengembalikan 400 karena kolom opsional
    // belum dimigrasi di database (`PGRST204` / `42703`), lepaskan kolom tersebut dan retry aman.
    if (upstreamRes.statusCode == 400 &&
        (ctx.method == 'POST' || ctx.method == 'PATCH') &&
        (sanitizedBodyBytes ?? ctx.rawBodyBytes).isNotEmpty) {
      upstreamRes = await _retryWithMissingColumnStripped(
        ctx: ctx,
        initialResponse: upstreamRes,
        initialBodyBytes: sanitizedBodyBytes ?? ctx.rawBodyBytes,
      );
    }

    // 7. Invalidasi cache publik otomatis jika Admin melakukan POST / PATCH / DELETE
    if (ctx.method != 'GET' && upstreamRes.statusCode < 300) {
      cacheService.invalidatePrefix('GET:${ctx.path}');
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

  /// Memfilter field JSON body agar hanya kolom yang ada di allowlist tabel yang diteruskan,
  /// serta mencegah pengiriman kolom `password` ke tabel `public.users`.
  Uint8List _sanitizeRequestBodyColumns({
    required String tableName,
    required Uint8List rawBytes,
  }) {
    final allowedCols = Validators.allowedColumnsByTable[tableName];
    if (allowedCols == null) return rawBytes;

    try {
      final decoded = jsonDecode(utf8.decode(rawBytes));
      if (decoded is Map) {
        final filtered = <String, dynamic>{};
        for (final entry in decoded.entries) {
          final key = entry.key.toString();
          if (allowedCols.contains(key) && key != 'password') {
            filtered[key] = entry.value;
          }
        }
        return Uint8List.fromList(utf8.encode(jsonEncode(filtered)));
      } else if (decoded is List) {
        final filteredList =
            decoded.map((item) {
              if (item is Map) {
                final filtered = <String, dynamic>{};
                for (final entry in item.entries) {
                  final key = entry.key.toString();
                  if (allowedCols.contains(key) && key != 'password') {
                    filtered[key] = entry.value;
                  }
                }
                return filtered;
              }
              return item;
            }).toList();
        return Uint8List.fromList(utf8.encode(jsonEncode(filteredList)));
      }
    } catch (_) {}
    return rawBytes;
  }

  Future<UpstreamResponseData> _retryWithMissingColumnStripped({
    required RequestContext ctx,
    required UpstreamResponseData initialResponse,
    required Uint8List initialBodyBytes,
  }) async {
    var currentRes = initialResponse;
    var currentBodyBytes = initialBodyBytes;

    final colRegex = RegExp(
      r"Could not find the '([^']+)' column|column [^.]*\.?([a-zA-Z0-9_]+) does not exist",
      caseSensitive: false,
    );

    for (var attempt = 0; attempt < 5; attempt++) {
      if (currentRes.statusCode != 400) break;
      final errText = utf8.decode(currentRes.bodyBytes, allowMalformed: true);
      final match = colRegex.firstMatch(errText);
      final missingCol = match?.group(1) ?? match?.group(2);
      if (missingCol == null || missingCol.isEmpty) break;

      try {
        final decoded = jsonDecode(utf8.decode(currentBodyBytes));
        var removed = false;
        if (decoded is Map) {
          if (decoded.containsKey(missingCol)) {
            decoded.remove(missingCol);
            removed = true;
          }
        } else if (decoded is List) {
          for (final item in decoded) {
            if (item is Map && item.containsKey(missingCol)) {
              item.remove(missingCol);
              removed = true;
            }
          }
        }
        if (!removed) break;

        currentBodyBytes = Uint8List.fromList(utf8.encode(jsonEncode(decoded)));
        currentRes = await supabaseService.forwardUserScopedRequest(
          ctx: ctx,
          overrideBodyBytes: currentBodyBytes,
        );
      } catch (_) {
        break;
      }
    }

    return currentRes;
  }
}
