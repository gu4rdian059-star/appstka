import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../config/app_env.dart';

class _EmbeddedPublicCacheEntry {
  final int statusCode;
  final Uint8List bodyBytes;
  final String contentType;
  final DateTime expiresAt;

  const _EmbeddedPublicCacheEntry({
    required this.statusCode,
    required this.bodyBytes,
    required this.contentType,
    required this.expiresAt,
  });

  bool isExpired(DateTime now) => now.isAfter(expiresAt);
}

/// ============================================================================
/// EMBEDDED LOCAL GATEWAY (Opsional — Khusus Development & Optimasi Lokal)
/// ============================================================================
/// Sesuai Bagian 3A Spesifikasi Keamanan:
/// 1. Berfungsi sebagai local development proxy, health check, dan cache data publik
///    (`stations` TTL 5 menit, `train_schedules` TTL 2 menit).
/// 2. TIDAK PERNAH menyimpan server secret (`BREVO_API_KEY`, `TURNSTILE_SECRET_KEY`,
///    `SUPABASE_SECRET_KEY`, atau `SUPABASE_SERVICE_ROLE_KEY`).
/// 3. Hanya menggunakan `SUPABASE_PUBLISHABLE_KEY` dan meneruskan JWT milik user
///    agar Row-Level Security (RLS) Supabase tetap berlaku penuh.
/// 4. Jika `Remote Dart Backend` (`remote_backend/bin/server.dart`) sudah berjalan
///    pada port `8787`, Embedded Gateway otomatis menyerahkan penanganan ke Remote Backend.
class EmbeddedGateway {
  static HttpServer? _server;
  static bool _starting = false;
  static final Map<String, _EmbeddedPublicCacheEntry> _publicCache = {};

  static const Map<String, Set<String>> _allowedPostgrestTables = {
    'stations': {'GET'},
    'train_schedules': {'GET'},
    'users': {'GET', 'POST', 'PATCH'},
    'bookings': {'GET', 'POST', 'PATCH', 'DELETE'},
    'payments': {'GET', 'POST', 'PATCH'},
    'cancellations': {'GET', 'POST', 'PATCH'},
    'recent_searches': {'GET', 'POST', 'PATCH', 'DELETE'},
    'train_notifications': {'GET', 'POST', 'PATCH'},
  };

  static Future<void> ensureStarted({int port = 8787}) async {
    if (_server != null || _starting) return;
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;

    _starting = true;
    try {
      // 1. Cek apakah Remote Dart Backend sudah aktif di port 8787
      final probe =
          HttpClient()..connectionTimeout = const Duration(milliseconds: 450);
      try {
        final req = await probe.getUrl(
          Uri.parse('http://127.0.0.1:$port/health'),
        );
        final res = await req.close().timeout(
          const Duration(milliseconds: 450),
        );
        if (res.statusCode == 200) {
          probe.close(force: true);
          _starting = false;
          return;
        }
      } catch (_) {
      } finally {
        probe.close(force: true);
      }

      // 2. Jika Remote Backend belum aktif pada Desktop/Mobile dev, jalankan Embedded Local Proxy
      //    HANYA menggunakan Publishable Key (TANPA Service Role Key!).
      final upstreamBase = Uri.parse(AppEnv.defaultCloudSupabaseUrl);
      const publishableKey = AppEnv.defaultCloudSupabaseAnonKey;
      final httpClient =
          HttpClient()
            ..connectionTimeout = const Duration(seconds: 12)
            ..idleTimeout = const Duration(seconds: 25);

      _server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        port,
        shared: true,
      );
      _server!.autoCompress = true;

      _server!.listen((HttpRequest req) async {
        try {
          _applyCorsAndSecurityHeaders(req);

          if (req.method.toUpperCase() == 'OPTIONS') {
            req.response.statusCode = HttpStatus.noContent;
            await req.response.close();
            return;
          }

          final path = req.uri.path;
          final method = req.method.toUpperCase();

          // Health check
          if (path == '/health' || path == '/api/health') {
            req.response.statusCode = HttpStatus.ok;
            req.response.headers.contentType = ContentType.json;
            req.response.write(
              jsonEncode({
                'status': 'ok',
                'service': 'tka-embedded-local-gateway',
                'mode': 'development_public_proxy',
                'holds_server_secrets': false,
                'embedded': true,
              }),
            );
            await req.response.close();
            return;
          }

          // Tolak operasi privileged yang membutuhkan server secret jika hanya Embedded Gateway yang aktif
          if (path.startsWith('/api/auth/password-reset') ||
              path.startsWith('/auth/v1/password-reset') ||
              path.startsWith('/brevo/') ||
              path.startsWith('/api/notifications/') ||
              path.startsWith('/api/security/turnstile')) {
            req.response.statusCode = HttpStatus.serviceUnavailable;
            req.response.headers.contentType = ContentType.json;
            req.response.write(
              jsonEncode({
                'success': false,
                'error': 'REMOTE_BACKEND_REQUIRED',
                'message':
                    'Operasi ini membutuhkan server secret dan hanya dapat dijalankan oleh Remote Dart Backend (remote_backend/bin/server.dart).',
              }),
            );
            await req.response.close();
            return;
          }

          // Validasi allowlist tabel jika mengakses /rest/v1/*
          if (path.startsWith('/rest/v1/')) {
            final remainder = path.substring('/rest/v1/'.length);
            final allowedMethods = _allowedPostgrestTables[remainder];
            if (remainder.isEmpty ||
                remainder.contains('/') ||
                allowedMethods == null ||
                !allowedMethods.contains(method)) {
              req.response.statusCode = HttpStatus.forbidden;
              req.response.headers.contentType = ContentType.json;
              req.response.write(
                jsonEncode({
                  'success': false,
                  'error': 'FORBIDDEN',
                  'message':
                      'Tabel atau method PostgREST tidak diizinkan pada Embedded Local Gateway.',
                }),
              );
              await req.response.close();
              return;
            }
          }

          // Cek cache data publik (stations: 5 menit, train_schedules: 2 menit)
          final cacheTtl = _publicCacheTtl(method, path);
          final cacheKey = 'GET:$path?${req.uri.query}';
          if (cacheTtl != null) {
            final hit = _publicCache[cacheKey];
            if (hit != null && !hit.isExpired(DateTime.now())) {
              req.response.statusCode = hit.statusCode;
              req.response.headers.set('content-type', hit.contentType);
              req.response.headers.set('X-TKA-Cache', 'HIT');
              req.response.add(hit.bodyBytes);
              await req.response.close();
              return;
            }
          }

          final bodyBytes = await req.fold<List<int>>(
            <int>[],
            (p, e) => p..addAll(e),
          );

          final targetUri = upstreamBase.replace(
            path: path,
            query: req.uri.query.isEmpty ? null : req.uri.query,
          );

          final upReq = await httpClient.openUrl(req.method, targetUri);
          upReq.followRedirects = false;

          const forwardable = {
            'accept',
            'content-type',
            'prefer',
            'range',
            'content-profile',
            'accept-profile',
            'x-client-info',
            'x-supabase-api-version',
            'x-upsert',
            'cache-control',
          };
          for (final name in forwardable) {
            final v = req.headers.value(name);
            if (v != null && v.isNotEmpty) {
              upReq.headers.set(name, v);
            }
          }

          // KEAMANAN: Selalu gunakan Publishable Key & pertahankan JWT pengguna (RLS aktif)
          upReq.headers.set('apikey', publishableKey);
          final incomingAuth = req.headers.value('authorization') ?? '';
          if (incomingAuth.startsWith('Bearer ') &&
              !incomingAuth.contains('tka-gateway-protected-client')) {
            upReq.headers.set('Authorization', incomingAuth);
          } else {
            upReq.headers.set('Authorization', 'Bearer $publishableKey');
          }

          if (bodyBytes.isNotEmpty) {
            upReq.contentLength = bodyBytes.length;
            upReq.add(bodyBytes);
          }

          final upRes = await upReq.close();
          final respBytes = Uint8List.fromList(
            await upRes.fold<List<int>>(<int>[], (p, e) => p..addAll(e)),
          );
          final ct =
              upRes.headers.value('content-type') ??
              'application/json; charset=utf-8';

          if (cacheTtl != null && upRes.statusCode == 200) {
            _publicCache[cacheKey] = _EmbeddedPublicCacheEntry(
              statusCode: 200,
              bodyBytes: respBytes,
              contentType: ct,
              expiresAt: DateTime.now().add(cacheTtl),
            );
          }

          req.response.statusCode = upRes.statusCode;
          req.response.headers.set('content-type', ct);
          final loc = upRes.headers.value('location');
          if (loc != null) req.response.headers.set('location', loc);
          req.response.add(respBytes);
          await req.response.close();
        } catch (_) {
          try {
            req.response.statusCode = HttpStatus.badGateway;
            await req.response.close();
          } catch (_) {}
        }
      });
    } catch (e) {
      debugPrint('ℹ️ EmbeddedGateway notice: $e');
    } finally {
      _starting = false;
    }
  }

  static Duration? _publicCacheTtl(String method, String path) {
    if (method != 'GET') return null;
    if (path == '/rest/v1/stations') return const Duration(minutes: 5);
    if (path == '/rest/v1/train_schedules') return const Duration(minutes: 2);
    return null;
  }

  static void _applyCorsAndSecurityHeaders(HttpRequest req) {
    final origin = req.headers.value('origin') ?? 'http://localhost:5500';
    req.response.headers.set('Access-Control-Allow-Origin', origin);
    req.response.headers.set('Vary', 'Origin');
    req.response.headers.set(
      'Access-Control-Allow-Methods',
      'GET, POST, PATCH, PUT, DELETE, OPTIONS, HEAD',
    );
    req.response.headers.set(
      'Access-Control-Allow-Headers',
      'authorization, apikey, content-type, prefer, x-client-info, '
      'x-supabase-api-version, content-profile, accept-profile, range, '
      'accept, x-upsert, cache-control, x-idempotency-key, x-request-id',
    );
    req.response.headers.set('X-Content-Type-Options', 'nosniff');
    req.response.headers.set('X-Frame-Options', 'DENY');
  }

  static Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    _publicCache.clear();
  }
}
