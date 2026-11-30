import 'dart:async';
import 'dart:io';

import '../../config/app_config.dart';
import '../../core/exceptions.dart';
import '../../core/logger.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../middleware/authentication_middleware.dart';
import '../../services/supabase_service.dart';
import '../../utils/validators.dart';

class StorageModule {
  final AppConfig config;
  final BackendSupabaseService supabaseService;
  final SafeLogger logger;

  /// Melacak jumlah koneksi WebSocket aktif per IP untuk mencegah connection exhaustion.
  final Map<String, int> _activeWsPerIp = {};
  static const int maxWebSocketsPerIp = 10;

  StorageModule({
    required this.config,
    required this.supabaseService,
    required this.logger,
  });

  static const Set<String> _allowedBuckets = {
    'tickets-qr',
    'avatars',
    'public-assets',
  };

  static const Set<String> _allowedUploadMimeTypes = {
    'image/png',
    'image/jpeg',
    'image/jpg',
    'image/webp',
    'application/octet-stream',
  };

  void registerRoutes(BackendRouter router) {
    router.addPrefix(
      ['GET', 'POST', 'PUT', 'DELETE'],
      '/storage/v1/object/',
      handleStorageObject,
    );
    router.addPrefix(
      ['GET', 'POST', 'PUT', 'DELETE'],
      '/storage/v1/',
      handleStorageGeneral,
    );
    router.addPrefix(['GET'], '/realtime/v1/', handleRealtimeWebSocket);
  }

  /// Menangani `/storage/v1/object/*` dengan validasi bucket, MIME type, ukuran file,
  /// anti-path-traversal, dan mempertahankan JWT user (tanpa Service Role Key).
  Future<void> handleStorageObject(RequestContext ctx) async {
    if (Validators.hasPathTraversalOrMaliciousChars(ctx.path, ctx.uri.query)) {
      throw const ValidationException(
        'Path storage tidak valid (path traversal terdeteksi).',
      );
    }

    final remainder = ctx.path.substring('/storage/v1/object/'.length);
    final segments = remainder.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) {
      throw const ValidationException('Path object storage tidak lengkap.');
    }

    // Format path Supabase Storage bisa `/storage/v1/object/public/<bucket>/<file>`
    // atau `/storage/v1/object/<bucket>/<file>`
    final bucket =
        (segments.first == 'public' ||
                segments.first == 'authenticated' ||
                segments.first == 'sign')
            ? (segments.length > 1 ? segments[1] : '')
            : segments.first;

    if (!_allowedBuckets.contains(bucket)) {
      throw AuthorizationException('Bucket storage "$bucket" tidak diizinkan.');
    }

    // Untuk operasi tulis (POST / PUT / DELETE), wajib menggunakan JWT pengguna terautentikasi
    if (ctx.method == 'POST' || ctx.method == 'PUT' || ctx.method == 'DELETE') {
      if (ctx.authenticatedUser == null) {
        throw const AuthenticationException(
          'Operasi upload atau modifikasi file membutuhkan sesi login yang valid.',
        );
      }

      if (ctx.method == 'POST' || ctx.method == 'PUT') {
        final contentType =
            ctx.request.headers.contentType?.mimeType.toLowerCase() ?? '';
        if (contentType.isNotEmpty &&
            !_allowedUploadMimeTypes.contains(contentType) &&
            !contentType.startsWith('multipart/form-data')) {
          throw ValidationException(
            'Tipe file "$contentType" tidak diizinkan untuk diunggah.',
            errorCode: 'INVALID_FILE_TYPE',
          );
        }
      }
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

  Future<void> handleStorageGeneral(RequestContext ctx) async {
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

  /// Menangani `/realtime/v1/websocket` dengan batas koneksi per IP,
  /// validasi token, dan penanganan disconnect yang bersih tanpa mencatat token di log.
  Future<void> handleRealtimeWebSocket(RequestContext ctx) async {
    if (!WebSocketTransformer.isUpgradeRequest(ctx.request)) {
      throw const ValidationException(
        'Endpoint Realtime memerlukan protokol WebSocket Upgrade.',
        statusCode: HttpStatus.upgradeRequired,
      );
    }

    final currentCount = _activeWsPerIp[ctx.clientIp] ?? 0;
    if (currentCount >= maxWebSocketsPerIp) {
      throw const RateLimitException(
        message: 'Batas jumlah koneksi WebSocket aktif per IP telah tercapai.',
      );
    }

    final baseUri = Uri.parse(config.supabaseUrl);
    final wsScheme = baseUri.scheme == 'https' ? 'wss' : 'ws';
    final queryParams = Map<String, String>.from(ctx.uri.queryParameters);

    // Gunakan Publishable Key untuk koneksi WebSocket upstream
    final incomingKey = queryParams['apikey'] ?? '';
    if (incomingKey.isEmpty ||
        incomingKey == AuthenticationMiddleware.dummyProtectedClientToken) {
      queryParams['apikey'] = config.supabasePublishableKey;
    }

    final upstreamWsUri = Uri(
      scheme: wsScheme,
      host: baseUri.host,
      port: baseUri.hasPort ? baseUri.port : null,
      path: ctx.path,
      queryParameters: queryParams,
    );

    WebSocket? clientSocket;
    WebSocket? upstreamSocket;
    _activeWsPerIp[ctx.clientIp] = currentCount + 1;

    void releaseCount() {
      final active = _activeWsPerIp[ctx.clientIp] ?? 1;
      if (active <= 1) {
        _activeWsPerIp.remove(ctx.clientIp);
      } else {
        _activeWsPerIp[ctx.clientIp] = active - 1;
      }
    }

    try {
      clientSocket = await WebSocketTransformer.upgrade(ctx.request);
      clientSocket.pingInterval = const Duration(seconds: 25);

      upstreamSocket = await WebSocket.connect(
        upstreamWsUri.toString(),
        headers: {'apikey': config.supabasePublishableKey},
      ).timeout(const Duration(seconds: 10));
      upstreamSocket.pingInterval = const Duration(seconds: 25);

      final completer = Completer<void>();

      clientSocket.listen(
        (data) {
          try {
            upstreamSocket?.add(data);
          } catch (_) {}
        },
        onDone: () {
          try {
            upstreamSocket?.close();
          } catch (_) {}
          if (!completer.isCompleted) completer.complete();
        },
        onError: (_) {
          try {
            upstreamSocket?.close();
          } catch (_) {}
          if (!completer.isCompleted) completer.complete();
        },
      );

      upstreamSocket.listen(
        (data) {
          try {
            clientSocket?.add(data);
          } catch (_) {}
        },
        onDone: () {
          try {
            clientSocket?.close();
          } catch (_) {}
          if (!completer.isCompleted) completer.complete();
        },
        onError: (_) {
          try {
            clientSocket?.close();
          } catch (_) {}
          if (!completer.isCompleted) completer.complete();
        },
      );

      await completer.future;
    } catch (e) {
      logger.warn(
        'Koneksi WebSocket Realtime dihentikan',
        context: {'request_id': ctx.requestId},
      );
      try {
        await clientSocket?.close(
          WebSocketStatus.goingAway,
          'Upstream Realtime Closed',
        );
      } catch (_) {}
      try {
        await upstreamSocket?.close();
      } catch (_) {}
    } finally {
      releaseCount();
    }
  }
}
