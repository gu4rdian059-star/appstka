import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/exceptions.dart';
import '../../core/logger.dart';
import '../../core/middleware.dart';
import '../../core/response.dart';
import '../../core/router.dart';
import '../../services/cache_service.dart';

/// Modul GET API Cuaca Stasiun berbasis Open-Meteo (`api.open-meteo.com`)
/// lengkap dengan cache publik 15 menit untuk mencegah CORS & menghemat latency.
class WeatherModule {
  final PublicCacheService cacheService;
  final SafeLogger logger;
  final http.Client _httpClient;

  static const Duration _cacheTtl = Duration(minutes: 15);
  static const Duration _upstreamTimeout = Duration(seconds: 6);

  WeatherModule({
    required this.cacheService,
    SafeLogger? logger,
    http.Client? httpClient,
  }) : logger = logger ?? const SafeLogger(),
       _httpClient = httpClient ?? http.Client();

  void registerRoutes(BackendRouter router) {
    router.addExact(['GET'], '/api/weather', handleGetWeather);
  }

  Future<void> handleGetWeather(RequestContext ctx) async {
    final queryParams = ctx.uri.queryParameters;
    final rawLat = queryParams['lat']?.trim() ?? '';
    final rawLng = queryParams['lng']?.trim() ?? '';
    final stationCode = (queryParams['station_code'] ?? '').trim().toUpperCase();
    final stationName = (queryParams['station_name'] ?? '').trim();

    final lat = double.tryParse(rawLat);
    final lng = double.tryParse(rawLng);
    if (lat == null ||
        lng == null ||
        lat < -90 ||
        lat > 90 ||
        lng < -180 ||
        lng > 180) {
      throw const ValidationException(
        'Parameter koordinat lat & lng tidak valid.',
      );
    }

    final cacheKey =
        'WEATHER:${lat.toStringAsFixed(2)},${lng.toStringAsFixed(2)}';
    final cached = cacheService.get(cacheKey);
    if (cached != null) {
      final decoded = jsonDecode(utf8.decode(cached.bodyBytes));
      if (decoded is Map<String, dynamic>) {
        final merged = <String, dynamic>{
          ...decoded,
          if (stationCode.isNotEmpty) 'station_code': stationCode,
          if (stationName.isNotEmpty) 'station_name': stationName,
          'from_cache': true,
        };
        await ApiResponse.sendJson(
          ctx.response,
          statusCode: 200,
          body: merged,
          requestId: ctx.requestId,
          extraHeaders: const {
            'Cache-Control': 'public, max-age=900',
            'X-TKA-Cache': 'HIT',
          },
        );
        return;
      }
    }

    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toStringAsFixed(4),
      'longitude': lng.toStringAsFixed(4),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
      'hourly': 'temperature_2m,precipitation_probability,weather_code',
      'forecast_days': '2',
      'timezone': 'Asia/Jakarta',
    });

    http.Response upstream;
    try {
      upstream = await _httpClient
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(_upstreamTimeout);
    } on TimeoutException {
      throw const UpstreamServiceException(
        'Layanan prakiraan cuaca Open-Meteo timeout.',
        504,
      );
    } catch (e) {
      logger.warn(
        'Gagal mengambil data cuaca Open-Meteo',
        context: {'error': e.toString()},
      );
      throw const UpstreamServiceException(
        'Gagal menghubungi server prakiraan cuaca Open-Meteo.',
        502,
      );
    }

    if (upstream.statusCode != 200) {
      throw UpstreamServiceException(
        'Open-Meteo mengembalikan status HTTP ${upstream.statusCode}.',
        502,
      );
    }

    final decoded = jsonDecode(upstream.body);
    if (decoded is! Map<String, dynamic>) {
      throw const UpstreamServiceException(
        'Format JSON Open-Meteo tidak valid.',
        502,
      );
    }

    final normalized = normalizeOpenMeteoResponse(
      decoded,
      latitude: lat,
      longitude: lng,
      stationCode: stationCode,
      stationName: stationName,
    );

    final encodedBytes = Uint8List.fromList(utf8.encode(jsonEncode(normalized)));
    cacheService.set(
      cacheKey,
      CachedHttpResponse(
        statusCode: 200,
        bodyBytes: encodedBytes,
        contentType: 'application/json; charset=utf-8',
        headers: const {'Cache-Control': 'public, max-age=900'},
        expiresAt: DateTime.now().add(_cacheTtl),
      ),
    );

    await ApiResponse.sendJson(
      ctx.response,
      statusCode: 200,
      body: normalized,
      requestId: ctx.requestId,
      extraHeaders: const {
        'Cache-Control': 'public, max-age=900',
        'X-TKA-Cache': 'MISS',
      },
    );
  }

  static Map<String, dynamic> normalizeOpenMeteoResponse(
    Map<String, dynamic> raw, {
    required double latitude,
    required double longitude,
    String stationCode = '',
    String stationName = '',
  }) {
    final current = raw['current'] is Map
        ? Map<String, dynamic>.from(raw['current'] as Map)
        : <String, dynamic>{};
    final hourly = raw['hourly'] is Map
        ? Map<String, dynamic>.from(raw['hourly'] as Map)
        : <String, dynamic>{};

    final tempC = _toDouble(current['temperature_2m']) ?? 27.0;
    final apparentC = _toDouble(current['apparent_temperature']) ?? tempC;
    final humidity = _toInt(current['relative_humidity_2m']) ?? 75;
    final windKmh = _toDouble(current['wind_speed_10m']) ?? 10.0;
    final weatherCode = _toInt(current['weather_code']) ?? 0;

    final times = (hourly['time'] as List?) ?? const [];
    final hTemps = (hourly['temperature_2m'] as List?) ?? const [];
    final hProbs = (hourly['precipitation_probability'] as List?) ?? const [];
    final hCodes = (hourly['weather_code'] as List?) ?? const [];

    final currentTimeStr = (current['time'] ?? '').toString();
    int startIdx = 0;
    if (currentTimeStr.length >= 13 && times.isNotEmpty) {
      final hourPrefix = currentTimeStr.substring(0, 13);
      final idx = times.indexWhere((t) => t.toString().startsWith(hourPrefix));
      if (idx >= 0) startIdx = idx;
    }

    final currentRainProb = startIdx < hProbs.length
        ? (_toInt(hProbs[startIdx]) ?? 0)
        : 0;

    final hourlyPreview = <Map<String, dynamic>>[];
    for (int i = startIdx; i < times.length && hourlyPreview.length < 6; i++) {
      final tStr = times[i].toString();
      final hhmm = tStr.length >= 16 ? tStr.substring(11, 16) : tStr;
      final hCode = i < hCodes.length ? (_toInt(hCodes[i]) ?? weatherCode) : weatherCode;
      final mapped = describeWmoCode(hCode);
      hourlyPreview.add({
        'time': hhmm,
        'temperature_c': i < hTemps.length ? (_toDouble(hTemps[i]) ?? tempC) : tempC,
        'precipitation_probability':
            i < hProbs.length ? (_toInt(hProbs[i]) ?? 0) : 0,
        'weather_code': hCode,
        'condition_label': mapped.label,
        'icon_key': mapped.iconKey,
      });
    }

    final mappedCurrent = describeWmoCode(weatherCode);
    final rainWarning =
        currentRainProb >= 50 ||
        mappedCurrent.iconKey == 'rain' ||
        mappedCurrent.iconKey == 'storm';

    return {
      'success': true,
      'source': 'open-meteo',
      'station_code': stationCode,
      'station_name': stationName,
      'latitude': latitude,
      'longitude': longitude,
      'temperature_c': tempC,
      'apparent_temperature_c': apparentC,
      'humidity': humidity,
      'wind_speed_kmh': windKmh,
      'precipitation_probability': currentRainProb,
      'weather_code': weatherCode,
      'condition_label': mappedCurrent.label,
      'icon_key': mappedCurrent.iconKey,
      'rain_warning': rainWarning,
      'hourly_preview': hourlyPreview,
      'from_cache': false,
      'fetched_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  static ({String label, String iconKey}) describeWmoCode(int code) {
    if (code == 0) return (label: 'Cerah', iconKey: 'sunny');
    if (code == 1 || code == 2) {
      return (label: 'Cerah Berawan', iconKey: 'partly_cloudy');
    }
    if (code == 3) return (label: 'Berawan', iconKey: 'cloudy');
    if (code == 45 || code == 48) {
      return (label: 'Berkabut', iconKey: 'fog');
    }
    if (code >= 51 && code <= 57) {
      return (label: 'Gerimis', iconKey: 'rain');
    }
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
      return (
        label: code == 65 || code == 82 ? 'Hujan Lebat' : 'Hujan Ringan',
        iconKey: 'rain',
      );
    }
    if (code >= 95 && code <= 99) {
      return (label: 'Badai Petir', iconKey: 'storm');
    }
    return (label: 'Berawan', iconKey: 'cloudy');
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  static int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '');
  }
}
