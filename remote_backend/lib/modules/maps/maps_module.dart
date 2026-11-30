import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../services/cache_service.dart';

class MapsModule {
  final AppConfig config;
  final PublicCacheService cacheService;
  final http.Client _httpClient;

  MapsModule({
    required this.config,
    required this.cacheService,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client() {
    // Pre-warm self-hosted MapLibre GL JS assets & Indonesia style.json di background
    // agar saat user membuka halaman Live Tracking, waktu respons < 1ms!
    unawaited(_prewarmAssetsAndStyle());
  }

  /// Cakupan geografis wilayah Indonesia yang telah divalidasi (`[west, south, east, north]`).
  static const List<double> indonesiaBounds = [94.8, -11.2, 141.2, 6.3];
  static const List<double> indonesiaCenter = [110.3695, -7.2504];

  /// Layer non-esensial / mikro-detail / global clutter yang dipangkas
  /// agar render WebGL Indonesia jauh lebih cepat & ringan.
  static const Set<String> _prunedMapStyleLayerIds = {
    'Building',
    'Building top',
    'Pathway outline',
    'Pathway',
    'Pathway labels',
    'Pedestrian labels',
    'Tunnel pathway',
    'Cemetery',
    'Stadium',
    'Grass',
    'Residential',
    'Pier',
    'Aviation line',
    'River intermittent',
    'Pond labels',
    'Bay labels (lines)',
    'Sea labels (lines)',
    'Village labels',
    'Continent labels',
    'Ocean labels',
    'Country labels disputed',
    'Disputed border',
  };

  static const Map<String, String> _allowedMapLibreFiles = {
    'maplibre-gl.mjs': 'text/javascript; charset=utf-8',
    'maplibre-gl-shared.mjs': 'text/javascript; charset=utf-8',
    'maplibre-gl-worker.mjs': 'text/javascript; charset=utf-8',
    'maplibre-gl.css': 'text/css; charset=utf-8',
  };

  static const String _styleCacheKey = 'MAP:STYLE_JSON:INDONESIA_V2';

  void registerRoutes(BackendRouter router) {
    router.addPrefix(
      ['GET'],
      '/api/map/lib/',
      handleSelfHostedMapLibreAsset,
    );
    router.addExact(['GET'], '/api/map/style.json', handleStyleJson);
    router.addExact(['GET'], '/maps/style.json', handleStyleJson);
    router.addPrefix(['GET'], '/maps/', handleTileProxy);
    router.addPrefix(['GET'], '/api/map/tiles/', handleTileProxy);
  }

  Future<void> _prewarmAssetsAndStyle() async {
    try {
      for (final fileName in _allowedMapLibreFiles.keys) {
        _loadAndCacheMapLibreAsset(fileName);
      }
      // Jangan prewarm via jaringan saat berada di unit test dengan dummy URL
      if (!config.supabaseUrl.contains('example-project.supabase.co')) {
        await _fetchAndCacheOptimizedStyle();
      }
    } catch (_) {}
  }

  CachedHttpResponse? _loadAndCacheMapLibreAsset(String fileName) {
    final contentType = _allowedMapLibreFiles[fileName];
    if (contentType == null) return null;

    final cacheKey = 'MAPLIBRE_LIB:$fileName';
    final existing = cacheService.get(cacheKey);
    if (existing != null) return existing;

    for (final candidate in [
      '../web/maplibre/$fileName',
      'web/maplibre/$fileName',
      'appstka/web/maplibre/$fileName',
    ]) {
      final f = File(candidate);
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        final entry = CachedHttpResponse(
          statusCode: 200,
          bodyBytes: bytes,
          contentType: contentType,
          headers: const {
            'Cache-Control': 'public, max-age=604800, immutable',
            'Cross-Origin-Resource-Policy': 'cross-origin',
          },
          expiresAt: DateTime.now().add(const Duration(days: 7)),
        );
        cacheService.set(cacheKey, entry);
        return entry;
      }
    }
    return null;
  }

  /// Menyajikan file self-hosted MapLibre GL JS 6.4.1 (`.mjs` & `.css`) dari `web/maplibre/`
  /// dengan MIME type `text/javascript` yang valid dan latency < 1ms dari RAM cache.
  Future<void> handleSelfHostedMapLibreAsset(RequestContext ctx) async {
    final fileName = ctx.path.substring('/api/map/lib/'.length).trim();
    final contentType = _allowedMapLibreFiles[fileName];
    if (contentType == null) {
      await ApiResponse.sendError(
        ctx.response,
        statusCode: HttpStatus.notFound,
        errorCode: 'MAPLIBRE_ASSET_NOT_FOUND',
        message: 'Asset MapLibre "$fileName" tidak ditemukan.',
        requestId: ctx.requestId,
      );
      return;
    }

    final cacheKey = 'MAPLIBRE_LIB:$fileName';
    final cachedHit = cacheService.get(cacheKey);
    final entry = cachedHit ?? _loadAndCacheMapLibreAsset(fileName);

    if (entry == null) {
      await ApiResponse.sendError(
        ctx.response,
        statusCode: HttpStatus.notFound,
        errorCode: 'MAPLIBRE_FILE_MISSING',
        message: 'File web/maplibre/$fileName tidak ditemukan di server.',
        requestId: ctx.requestId,
      );
      return;
    }

    await ApiResponse.sendBytes(
      ctx.response,
      statusCode: 200,
      bytes: entry.bodyBytes,
      contentType: ContentType.parse(entry.contentType),
      requestId: ctx.requestId,
      extraHeaders: {
        ...entry.headers,
        'X-TKA-Cache': cachedHit != null ? 'HIT' : 'MISS',
      },
    );
  }

  Future<CachedHttpResponse> _fetchAndCacheOptimizedStyle() async {
    Map<String, dynamic> styleMap;
    final hasValidStyleUrl =
        config.maptilerStyleUrl.isNotEmpty &&
        !config.maptilerStyleUrl.contains('your-maptiler-key');
    final hasValidKey =
        config.maptilerApiKey.isNotEmpty &&
        config.maptilerApiKey != 'your-maptiler-key' &&
        !config.maptilerApiKey.startsWith('replace_with');

    if (hasValidStyleUrl || hasValidKey) {
      try {
        final upstreamStyleUrl =
            hasValidStyleUrl
                ? config.maptilerStyleUrl
                : 'https://api.maptiler.com/maps/streets-v2/style.json?key=${Uri.encodeQueryComponent(config.maptilerApiKey)}';
        final res = await _httpClient
            .get(
              Uri.parse(upstreamStyleUrl),
              headers: const {'Accept': 'application/json'},
            )
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final decoded = jsonDecode(res.body);
          if (decoded is Map<String, dynamic>) {
            styleMap = await _optimizeStyleForIndonesia(decoded);
          } else {
            styleMap = _buildFallbackIndonesiaStyle();
          }
        } else {
          styleMap = _buildFallbackIndonesiaStyle();
        }
      } catch (_) {
        styleMap = _buildFallbackIndonesiaStyle();
      }
    } else {
      styleMap = _buildFallbackIndonesiaStyle();
    }

    final encodedBytes = Uint8List.fromList(utf8.encode(jsonEncode(styleMap)));
    final cachedEntry = CachedHttpResponse(
      statusCode: 200,
      bodyBytes: encodedBytes,
      contentType: 'application/json; charset=utf-8',
      headers: const {
        'Cache-Control': 'public, max-age=3600',
        'X-Map-Region': 'Indonesia-Only',
      },
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    cacheService.set(_styleCacheKey, cachedEntry);
    return cachedEntry;
  }

  Future<void> handleStyleJson(RequestContext ctx) async {
    final cached = cacheService.get(_styleCacheKey);
    if (cached != null) {
      await ApiResponse.sendBytes(
        ctx.response,
        statusCode: 200,
        bytes: cached.bodyBytes,
        contentType: ContentType.json,
        requestId: ctx.requestId,
        extraHeaders: {...cached.headers, 'X-TKA-Cache': 'HIT'},
      );
      return;
    }

    final fresh = await _fetchAndCacheOptimizedStyle();
    await ApiResponse.sendBytes(
      ctx.response,
      statusCode: 200,
      bytes: fresh.bodyBytes,
      contentType: ContentType.json,
      requestId: ctx.requestId,
      extraHeaders: {...fresh.headers, 'X-TKA-Cache': 'MISS'},
    );
  }

  Future<void> handleTileProxy(RequestContext ctx) async {
    final subPath = ctx.path.substring('/maps/'.length);
    if (subPath.isEmpty || subPath == 'style.json') {
      await handleStyleJson(ctx);
      return;
    }

    final queryParams = Map<String, String>.from(ctx.uri.queryParameters);
    if (config.maptilerApiKey.isNotEmpty && !queryParams.containsKey('key')) {
      queryParams['key'] = config.maptilerApiKey;
    }

    final targetUri = Uri.https('api.maptiler.com', '/$subPath', queryParams);
    final res = await _httpClient
        .get(targetUri)
        .timeout(const Duration(seconds: 10));

    final ct = res.headers['content-type'] ?? 'application/octet-stream';
    await ApiResponse.sendBytes(
      ctx.response,
      statusCode: res.statusCode,
      bytes: res.bodyBytes,
      contentType: ContentType.parse(ct),
      requestId: ctx.requestId,
      extraHeaders: {'Cache-Control': 'public, max-age=3600'},
    );
  }

  Future<Map<String, dynamic>> _optimizeStyleForIndonesia(
    Map<String, dynamic> raw,
  ) async {
    final optimized = Map<String, dynamic>.from(raw);
    optimized['center'] = indonesiaCenter;
    optimized['zoom'] = 6.2;

    // 1. Inline TileJSON langsung ke dalam style.json (hemat 1x round-trip jaringan)
    //    dan kunci bounds ke Indonesia [94.8, -11.2, 141.2, 6.3]
    if (optimized['sources'] is Map) {
      final sources = Map<String, dynamic>.from(optimized['sources'] as Map);
      for (final entry in sources.entries) {
        if (entry.value is Map) {
          final src = Map<String, dynamic>.from(entry.value as Map);
          if (src['type'] == 'vector') {
            final srcUrl = (src['url'] ?? '').toString().trim();
            if (srcUrl.isNotEmpty) {
              try {
                final tjRes = await _httpClient
                    .get(
                      Uri.parse(srcUrl),
                      headers: const {'Accept': 'application/json'},
                    )
                    .timeout(const Duration(seconds: 5));
                if (tjRes.statusCode == 200) {
                  final tj = jsonDecode(tjRes.body);
                  if (tj is Map &&
                      tj['tiles'] is List &&
                      (tj['tiles'] as List).isNotEmpty) {
                    src.remove('url');
                    src['tiles'] = tj['tiles'];
                    if (tj['attribution'] != null) {
                      src['attribution'] = tj['attribution'];
                    }
                    src['minzoom'] = tj['minzoom'] is num ? (tj['minzoom'] as num).toInt() : 4;
                    src['maxzoom'] = tj['maxzoom'] is num ? (tj['maxzoom'] as num).toInt() : 14;
                  }
                }
              } catch (_) {}
            }
          }
          src['bounds'] = indonesiaBounds;
          src['attribution'] ??=
              '&copy; MapTiler &copy; OpenStreetMap contributors';
          sources[entry.key] = src;
        }
      }
      optimized['sources'] = sources;
    }

    // 2. Pangkas 22 layer mikro/global agar WebGL me-render jauh lebih cepat
    if (optimized['layers'] is List) {
      final layers = optimized['layers'] as List;
      optimized['layers'] =
          layers.where((layer) {
            if (layer is Map) {
              final id = (layer['id'] ?? '').toString();
              return !_prunedMapStyleLayerIds.contains(id);
            }
            return true;
          }).toList();
    }

    return optimized;
  }

  Map<String, dynamic> _buildFallbackIndonesiaStyle() {
    return {
      'version': 8,
      'name': 'TKA Rail Indonesia Optimized Style',
      'center': indonesiaCenter,
      'zoom': 6.2,
      'sources': {
        'osm-indonesia': {
          'type': 'raster',
          'tiles': ['https://tile.openstreetmap.org/{z}/{x}/{y}.png'],
          'tileSize': 256,
          'bounds': indonesiaBounds,
          'maxzoom': 18,
          'attribution': '&copy; MapTiler &copy; OpenStreetMap contributors',
        },
      },
      'layers': [
        {
          'id': 'osm-indonesia-layer',
          'type': 'raster',
          'source': 'osm-indonesia',
          'minzoom': 4,
          'maxzoom': 19,
        },
      ],
    };
  }
}
