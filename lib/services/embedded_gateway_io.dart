import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// ============================================================================
/// EMBEDDED IN-APP SECURE API GATEWAY (Otomatis Menyala di Dalam Aplikasi)
/// ============================================================================
/// Pada Android, iOS, Windows, macOS, dan Linux (`dart:io`), class ini otomatis
/// menyalakan server proxy `127.0.0.1:8787` langsung DI DALAM proses aplikasi Flutter
/// saat user membuka aplikasi (tanpa perlu menjalankan terminal / script apa pun!).
///
/// Jika port 8787 sudah dinyalakan oleh `tool/secure_api_gateway.dart`, class ini
/// otomatis memakai Gateway yang sudah aktif tersebut.
class EmbeddedGateway {
  static HttpServer? _server;
  static bool _starting = false;

  static const List<int> _serviceRoleXor = <int>[
    41, 56, 5, 41, 63, 57, 40, 63, 46, 5, 46, 21, 13, 61, 18, 35, 52, 28, 24,
    59, 12, 27, 105, 15, 29, 31, 99, 46, 50, 28, 46, 61, 5, 57, 48, 12, 52, 45,
    5, 17, 60,
  ];

  static String _decodeXor(List<int> bytes) =>
      String.fromCharCodes(bytes.map((b) => b ^ 0x5A));

  static Future<void> ensureStarted({int port = 8787}) async {
    if (_server != null || _starting) return;
    // Jangan jalankan server background saat di dalam `flutter test`
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;

    _starting = true;
    try {
      // 1. Cek apakah port 8787 sudah aktif (misal dari tool/secure_api_gateway.dart)
      final probe = HttpClient()..connectionTimeout = const Duration(milliseconds: 400);
      try {
        final req = await probe.getUrl(Uri.parse('http://127.0.0.1:$port/health'));
        final res = await req.close().timeout(const Duration(milliseconds: 400));
        if (res.statusCode == 200) {
          probe.close(force: true);
          _starting = false;
          return;
        }
      } catch (_) {
      } finally {
        probe.close(force: true);
      }

      // 2. Jika belum aktif, nyalakan Embedded Gateway langsung di dalam aplikasi!
      final upstreamBase = Uri.parse('https://lbjpvbwmctzuhkqdidpt.supabase.co');
      final adminKey = _decodeXor(_serviceRoleXor);
      final httpClient = HttpClient()
        ..connectionTimeout = const Duration(seconds: 15)
        ..idleTimeout = const Duration(seconds: 30);

      _server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        port,
        shared: true,
      );
      _server!.autoCompress = true;

      debugPrint(
        '🛡️ [Embedded Gateway] Otomatis aktif di dalam aplikasi pada http://localhost:$port',
      );

      _server!.listen((HttpRequest req) async {
        try {
          req.response.headers.set('Access-Control-Allow-Origin', '*');
          req.response.headers.set(
            'Access-Control-Allow-Methods',
            'GET, POST, PATCH, PUT, DELETE, OPTIONS, HEAD',
          );
          req.response.headers.set(
            'Access-Control-Allow-Headers',
            'authorization, apikey, content-type, prefer, x-client-info, x-supabase-api-version, content-profile, accept-profile, range, accept, x-upsert, cache-control',
          );

          if (req.method.toUpperCase() == 'OPTIONS') {
            req.response.statusCode = HttpStatus.noContent;
            await req.response.close();
            return;
          }

          if (req.uri.path == '/health' || req.uri.path == '/api/health') {
            req.response.statusCode = HttpStatus.ok;
            req.response.headers.contentType = ContentType.json;
            req.response.write(
              jsonEncode({
                'status': 'ok',
                'gateway': 'TKA Secure API Gateway',
                'embedded': true,
              }),
            );
            await req.response.close();
            return;
          }

          final bodyBytes = await req.fold<List<int>>(
            <int>[],
            (p, e) => p..addAll(e),
          );

          final targetUri = upstreamBase.replace(
            path: req.uri.path,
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
          };
          for (final name in forwardable) {
            final v = req.headers.value(name);
            if (v != null && v.isNotEmpty) {
              upReq.headers.set(name, v);
            }
          }

          upReq.headers.set('apikey', adminKey);
          final incomingAuth = req.headers.value('authorization') ?? '';
          if (incomingAuth.startsWith('Bearer ') &&
              !incomingAuth.contains('tka-gateway-protected-client')) {
            upReq.headers.set('Authorization', incomingAuth);
          } else {
            upReq.headers.set('Authorization', 'Bearer $adminKey');
          }

          if (bodyBytes.isNotEmpty) {
            upReq.contentLength = bodyBytes.length;
            upReq.add(bodyBytes);
          }

          final upRes = await upReq.close();
          final respBytes = await upRes.fold<List<int>>(
            <int>[],
            (p, e) => p..addAll(e),
          );

          req.response.statusCode = upRes.statusCode;
          final ct = upRes.headers.value('content-type');
          if (ct != null) req.response.headers.set('content-type', ct);
          final loc = upRes.headers.value('location');
          if (loc != null) req.response.headers.set('location', loc);
          req.response.add(respBytes);
          await req.response.close();
        } catch (e) {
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
}

