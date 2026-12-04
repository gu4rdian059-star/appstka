import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/app_env.dart';
import 'train_tracking_service.dart';

class HourlyWeatherSlot {
  final String time;
  final double temperatureC;
  final int precipitationProbability;
  final int weatherCode;
  final String conditionLabel;
  final String iconKey;

  const HourlyWeatherSlot({
    required this.time,
    required this.temperatureC,
    required this.precipitationProbability,
    required this.weatherCode,
    required this.conditionLabel,
    required this.iconKey,
  });

  factory HourlyWeatherSlot.fromMap(Map<String, dynamic> map) {
    final code = _toInt(map['weather_code']) ?? 0;
    final desc = WeatherService.describeWmoCode(code);
    return HourlyWeatherSlot(
      time: (map['time'] ?? '').toString(),
      temperatureC: _toDouble(map['temperature_c']) ?? 27.0,
      precipitationProbability: _toInt(map['precipitation_probability']) ?? 0,
      weatherCode: code,
      conditionLabel: (map['condition_label'] ?? desc.label).toString(),
      iconKey: (map['icon_key'] ?? desc.iconKey).toString(),
    );
  }
}

class StationWeatherForecast {
  final String stationCode;
  final String stationName;
  final double latitude;
  final double longitude;
  final double temperatureC;
  final double apparentTempC;
  final int humidity;
  final double windSpeedKmh;
  final int precipitationProbability;
  final int weatherCode;
  final String conditionLabel;
  final String iconKey;
  final bool rainWarning;
  final List<HourlyWeatherSlot> hourlyPreview;
  final DateTime fetchedAt;
  final bool fromCache;

  const StationWeatherForecast({
    required this.stationCode,
    required this.stationName,
    required this.latitude,
    required this.longitude,
    required this.temperatureC,
    required this.apparentTempC,
    required this.humidity,
    required this.windSpeedKmh,
    required this.precipitationProbability,
    required this.weatherCode,
    required this.conditionLabel,
    required this.iconKey,
    required this.rainWarning,
    required this.hourlyPreview,
    required this.fetchedAt,
    this.fromCache = false,
  });

  factory StationWeatherForecast.fromNormalizedJson(
    Map<String, dynamic> json, {
    String? overrideCode,
    String? overrideName,
    bool? overrideCacheFlag,
  }) {
    final code = _toInt(json['weather_code']) ?? 0;
    final desc = WeatherService.describeWmoCode(code);
    final rawHourly = (json['hourly_preview'] as List?) ?? const [];
    return StationWeatherForecast(
      stationCode:
          (overrideCode ?? json['station_code'] ?? '').toString().trim(),
      stationName:
          (overrideName ?? json['station_name'] ?? '').toString().trim(),
      latitude: _toDouble(json['latitude']) ?? 0,
      longitude: _toDouble(json['longitude']) ?? 0,
      temperatureC: _toDouble(json['temperature_c']) ?? 27.0,
      apparentTempC: _toDouble(json['apparent_temperature_c']) ??
          (_toDouble(json['temperature_c']) ?? 27.0),
      humidity: _toInt(json['humidity']) ?? 75,
      windSpeedKmh: _toDouble(json['wind_speed_kmh']) ?? 10.0,
      precipitationProbability: _toInt(json['precipitation_probability']) ?? 0,
      weatherCode: code,
      conditionLabel: (json['condition_label'] ?? desc.label).toString(),
      iconKey: (json['icon_key'] ?? desc.iconKey).toString(),
      rainWarning: json['rain_warning'] == true,
      hourlyPreview: rawHourly
          .whereType<Map>()
          .map((e) => HourlyWeatherSlot.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      fetchedAt:
          DateTime.tryParse((json['fetched_at'] ?? '').toString()) ??
          DateTime.now(),
      fromCache: overrideCacheFlag ?? (json['from_cache'] == true),
    );
  }
}

/// Service GET API Prakiraan Cuaca Stasiun berbasis Open-Meteo.
/// Mendukung proxy `remote_backend` (`/api/weather`) + fallback langsung ke `api.open-meteo.com`
/// serta cache in-memory 15 menit.
class WeatherService {
  static http.Client _httpClient = http.Client();
  static const Duration _cacheTtl = Duration(minutes: 15);
  static String? lastError;

  static final Map<String, ({StationWeatherForecast data, DateTime expiresAt})>
  _memoryCache = {};
  static final Map<String, ({double lat, double lng})> _dynamicCoordCache = {};
  static final Map<String, Future<StationWeatherForecast?>> _inFlight = {};

  static void setHttpClientForTesting(http.Client? client) {
    _httpClient = client ?? http.Client();
  }

  static void clearCacheForTesting() {
    _memoryCache.clear();
    _dynamicCoordCache.clear();
    _inFlight.clear();
  }

  /// Koordinat fallback stasiun kereta api Indonesia berdasarkan kode stasiun.
  static const Map<String, ({double lat, double lng, String city})>
  _knownStationCoords = {
    'GMR': (lat: -6.1767, lng: 106.8307, city: 'Jakarta Pusat'),
    'PSE': (lat: -6.1748, lng: 106.8442, city: 'Jakarta Pusat'),
    'JAKK': (lat: -6.1376, lng: 106.8146, city: 'Jakarta Barat'),
    'THB': (lat: -6.1859, lng: 106.8108, city: 'Jakarta Pusat'),
    'JNG': (lat: -6.2151, lng: 106.8705, city: 'Jatinegara'),
    'MRI': (lat: -6.2099, lng: 106.8502, city: 'Manggarai'),
    'BOO': (lat: -6.5957, lng: 106.7905, city: 'Bogor'),
    'DP': (lat: -6.4046, lng: 106.8172, city: 'Depok'),
    'BKS': (lat: -6.2361, lng: 106.9993, city: 'Bekasi'),
    'CKR': (lat: -6.2557, lng: 107.1456, city: 'Cikarang'),
    'KWG': (lat: -6.3054, lng: 107.3002, city: 'Karawang'),
    'CKP': (lat: -6.4063, lng: 107.4609, city: 'Cikampek'),
    'PWK': (lat: -6.5531, lng: 107.4465, city: 'Purwakarta'),
    'PDL': (lat: -6.8434, lng: 107.4979, city: 'Padalarang'),
    'BD': (lat: -6.9125, lng: 107.6024, city: 'Bandung'),
    'KAC': (lat: -6.9254, lng: 107.6461, city: 'Kiaracondong'),
    'CMI': (lat: -6.8856, lng: 107.5359, city: 'Cimahi'),
    'GRT': (lat: -7.2111, lng: 107.9022, city: 'Garut'),
    'TSM': (lat: -7.3228, lng: 108.2242, city: 'Tasikmalaya'),
    'BJR': (lat: -7.3728, lng: 108.5326, city: 'Banjar'),
    'CN': (lat: -6.7056, lng: 108.5553, city: 'Cirebon'),
    'CNP': (lat: -6.7164, lng: 108.5542, city: 'Cirebon'),
    'BB': (lat: -6.8712, lng: 109.0487, city: 'Brebes'),
    'TG': (lat: -6.8673, lng: 109.1424, city: 'Tegal'),
    'PML': (lat: -6.8907, lng: 109.3812, city: 'Pemalang'),
    'PK': (lat: -6.8895, lng: 109.6644, city: 'Pekalongan'),
    'WLR': (lat: -6.9683, lng: 110.0686, city: 'Weleri'),
    'SMC': (lat: -6.9735, lng: 110.4094, city: 'Semarang'),
    'SMT': (lat: -6.9645, lng: 110.4278, city: 'Semarang'),
    'PWT': (lat: -7.4193, lng: 109.2220, city: 'Purwokerto'),
    'KYA': (lat: -7.6132, lng: 109.2547, city: 'Kroya'),
    'GB': (lat: -7.6095, lng: 109.5123, city: 'Gombong'),
    'KB': (lat: -7.6725, lng: 109.6626, city: 'Kebumen'),
    'KTA': (lat: -7.7213, lng: 109.9041, city: 'Kutoarjo'),
    'WT': (lat: -7.8588, lng: 110.1583, city: 'Wates'),
    'YK': (lat: -7.7892, lng: 110.3635, city: 'Yogyakarta'),
    'LPN': (lat: -7.7905, lng: 110.3755, city: 'Yogyakarta'),
    'KLT': (lat: -7.7124, lng: 110.6033, city: 'Klaten'),
    'SLO': (lat: -7.5561, lng: 110.8213, city: 'Solo'),
    'PWS': (lat: -7.5644, lng: 110.8012, city: 'Solo'),
    'SR': (lat: -7.4292, lng: 111.0211, city: 'Sragen'),
    'GD': (lat: -7.4496, lng: 111.4258, city: 'Ngawi'),
    'NGW': (lat: -7.4496, lng: 111.4258, city: 'Ngawi'),
    'CU': (lat: -7.1528, lng: 111.5914, city: 'Cepu'),
    'CE': (lat: -7.1528, lng: 111.5914, city: 'Cepu'),
    'BJ': (lat: -7.1636, lng: 111.8861, city: 'Bojonegoro'),
    'BBT': (lat: -7.1059, lng: 112.1642, city: 'Babat'),
    'LMG': (lat: -7.1145, lng: 112.4178, city: 'Lamongan'),
    'MN': (lat: -7.6194, lng: 111.5240, city: 'Madiun'),
    'KTS': (lat: -7.5906, lng: 112.1039, city: 'Kertosono'),
    'JG': (lat: -7.5579, lng: 112.2314, city: 'Jombang'),
    'MR': (lat: -7.4726, lng: 112.4337, city: 'Mojokerto'),
    'KD': (lat: -7.8174, lng: 112.0156, city: 'Kediri'),
    'TA': (lat: -8.0632, lng: 111.9036, city: 'Tulungagung'),
    'BL': (lat: -8.1011, lng: 112.1631, city: 'Blitar'),
    'WLG': (lat: -8.0819, lng: 112.3167, city: 'Wlingi'),
    'KPN': (lat: -8.1286, lng: 112.5736, city: 'Kepanjen'),
    'ML': (lat: -7.9773, lng: 112.6370, city: 'Malang'),
    'SGU': (lat: -7.2654, lng: 112.7521, city: 'Surabaya'),
    'SBI': (lat: -7.2484, lng: 112.7313, city: 'Surabaya'),
    'SB': (lat: -7.2439, lng: 112.7405, city: 'Surabaya'),
    'SDA': (lat: -7.4565, lng: 112.7128, city: 'Sidoarjo'),
    'BG': (lat: -7.5998, lng: 112.7798, city: 'Bangil'),
    'PS': (lat: -7.6430, lng: 112.9070, city: 'Pasuruan'),
    'PB': (lat: -7.7445, lng: 113.2149, city: 'Probolinggo'),
    'JR': (lat: -8.1654, lng: 113.7024, city: 'Jember'),
    'BW': (lat: -8.2191, lng: 114.3691, city: 'Banyuwangi'),
    'KTG': (lat: -8.1419, lng: 114.3976, city: 'Banyuwangi'),
    'MDN': (lat: 3.5914, lng: 98.6805, city: 'Medan'),
    'KPT': (lat: -3.0258, lng: 104.7419, city: 'Palembang'),
    'TNK': (lat: -5.4112, lng: 105.2584, city: 'Bandar Lampung'),
    'PD': (lat: -0.9412, lng: 100.3712, city: 'Padang'),
    'BSH': (lat: -6.1256, lng: 106.6559, city: 'Tangerang'),
    'REG': (lat: -7.5000, lng: 112.6000, city: 'Jawa Timur'),
  };

  static ({double lat, double lng})? resolveCoordinates({
    required String stationCode,
    String stationName = '',
    double? latitude,
    double? longitude,
  }) {
    if (latitude != null &&
        longitude != null &&
        latitude.abs() > 0.001 &&
        longitude.abs() > 0.001) {
      return (lat: latitude, lng: longitude);
    }

    final upper = stationCode.trim().toUpperCase();
    for (final s in TrainTrackingService.stationsNotifier.value) {
      if (s.code.toUpperCase() == upper &&
          s.latitude.abs() > 0.001 &&
          s.longitude.abs() > 0.001) {
        return (lat: s.latitude, lng: s.longitude);
      }
    }

    final known = _knownStationCoords[upper];
    if (known != null) {
      return (lat: known.lat, lng: known.lng);
    }

    final dynKey = '${upper}_${stationName.trim().toLowerCase()}';
    final cachedDyn = _dynamicCoordCache[dynKey];
    if (cachedDyn != null) return cachedDyn;

    final lowerName = stationName
        .toLowerCase()
        .replaceAll('stasiun ', '')
        .trim();
    if (lowerName.isNotEmpty) {
      for (final entry in _knownStationCoords.values) {
        if (lowerName.contains(entry.city.toLowerCase())) {
          return (lat: entry.lat, lng: entry.lng);
        }
      }
    }
    return null;
  }

  static Future<({double lat, double lng})?> _geocodeStationByName(
    String stationCode,
    String stationName,
  ) async {
    final cleaned = stationName
        .replaceAll(RegExp(r'\(.*?\)'), '')
        .replaceAll(RegExp(r'^stasiun\s+', caseSensitive: false), '')
        .trim();
    if (cleaned.isEmpty) return null;

    final dynKey = '${stationCode.trim().toUpperCase()}_${stationName.trim().toLowerCase()}';
    final existing = _dynamicCoordCache[dynKey];
    if (existing != null) return existing;

    try {
      final geoUri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
        'name': cleaned,
        'count': '1',
        'language': 'id',
        'format': 'json',
      });
      final resp = await _httpClient
          .get(geoUri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 4));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic> && decoded['results'] is List) {
          final results = decoded['results'] as List;
          if (results.isNotEmpty && results.first is Map) {
            final first = Map<String, dynamic>.from(results.first as Map);
            final lat = _toDouble(first['latitude']);
            final lng = _toDouble(first['longitude']);
            if (lat != null && lng != null) {
              final resolved = (lat: lat, lng: lng);
              _dynamicCoordCache[dynKey] = resolved;
              return resolved;
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// Mengambil prakiraan cuaca stasiun melalui GET API:
  /// 1) `remote_backend` (`GET /api/weather`)
  /// 2) Fallback langsung ke Open-Meteo (`GET https://api.open-meteo.com/v1/forecast`)
  static Future<StationWeatherForecast?> getWeatherForStation({
    required String stationCode,
    String stationName = '',
    double? latitude,
    double? longitude,
    bool forceRefresh = false,
  }) async {
    var coords = resolveCoordinates(
      stationCode: stationCode,
      stationName: stationName,
      latitude: latitude,
      longitude: longitude,
    );
    coords ??= await _geocodeStationByName(stationCode, stationName);
    if (coords == null) return null;

    final cacheKey =
        '${coords.lat.toStringAsFixed(2)},${coords.lng.toStringAsFixed(2)}';
    final now = DateTime.now();

    if (!forceRefresh) {
      final cached = _memoryCache[cacheKey];
      if (cached != null && cached.expiresAt.isAfter(now)) {
        return StationWeatherForecast(
          stationCode: stationCode.toUpperCase(),
          stationName: stationName.isNotEmpty
              ? stationName
              : cached.data.stationName,
          latitude: cached.data.latitude,
          longitude: cached.data.longitude,
          temperatureC: cached.data.temperatureC,
          apparentTempC: cached.data.apparentTempC,
          humidity: cached.data.humidity,
          windSpeedKmh: cached.data.windSpeedKmh,
          precipitationProbability: cached.data.precipitationProbability,
          weatherCode: cached.data.weatherCode,
          conditionLabel: cached.data.conditionLabel,
          iconKey: cached.data.iconKey,
          rainWarning: cached.data.rainWarning,
          hourlyPreview: cached.data.hourlyPreview,
          fetchedAt: cached.data.fetchedAt,
          fromCache: true,
        );
      }
    }

    final existingFuture = _inFlight[cacheKey];
    if (existingFuture != null && !forceRefresh) {
      return existingFuture;
    }

    final future = _fetchWithFallback(
      stationCode: stationCode.toUpperCase(),
      stationName: stationName,
      lat: coords.lat,
      lng: coords.lng,
      cacheKey: cacheKey,
    );
    _inFlight[cacheKey] = future;
    try {
      return await future;
    } finally {
      _inFlight.remove(cacheKey);
    }
  }

  static Future<StationWeatherForecast?> _fetchWithFallback({
    required String stationCode,
    required String stationName,
    required double lat,
    required double lng,
    required String cacheKey,
  }) async {
    lastError = null;

    // 1. Panggil langsung Open-Meteo GET API (CORS: *, tanpa header custom agar bebas preflight & tanpa terhambat localhost:8787 offline)
    try {
      final meteoUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(4),
        'longitude': lng.toStringAsFixed(4),
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
        'hourly': 'temperature_2m,precipitation_probability,weather_code',
        'forecast_days': '2',
        'timezone': 'Asia/Jakarta',
      });
      final resp = await _httpClient
          .get(meteoUri)
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map<String, dynamic>) {
          final forecast = parseDirectOpenMeteo(
            decoded,
            latitude: lat,
            longitude: lng,
            stationCode: stationCode,
            stationName: stationName,
          );
          _memoryCache[cacheKey] = (
            data: forecast,
            expiresAt: DateTime.now().add(_cacheTtl),
          );
          return forecast;
        }
      } else {
        lastError = 'HTTP ${resp.statusCode}';
      }
    } catch (e) {
      lastError = e is TimeoutException ? 'Timeout koneksi cuaca' : e.toString();
      debugPrint('[WeatherService] Direct Open-Meteo gagal ($stationCode): $e');
    }

    // 2. Fallback via Remote Dart Backend proxy jika tersedia
    final backendBase = AppEnv.remoteBackendUrl.trim();
    if (backendBase.isNotEmpty) {
      try {
        final baseUri = Uri.parse(backendBase);
        final cleanPath = baseUri.path.endsWith('/')
            ? baseUri.path.substring(0, baseUri.path.length - 1)
            : baseUri.path;
        final proxyUri = baseUri.replace(
          path: '$cleanPath/api/weather',
          queryParameters: {
            'lat': lat.toStringAsFixed(4),
            'lng': lng.toStringAsFixed(4),
            'station_code': stationCode,
            'station_name': stationName,
          },
        );
        final resp = await _httpClient
            .get(proxyUri)
            .timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final decoded = jsonDecode(resp.body);
          if (decoded is Map<String, dynamic> && decoded['success'] == true) {
            final forecast = StationWeatherForecast.fromNormalizedJson(
              decoded,
              overrideCode: stationCode,
              overrideName: stationName,
            );
            _memoryCache[cacheKey] = (
              data: forecast,
              expiresAt: DateTime.now().add(_cacheTtl),
            );
            return forecast;
          }
        }
      } catch (e) {
        debugPrint('[WeatherService] Proxy backend gagal ($stationCode): $e');
      }
    }
    return null;
  }

  static StationWeatherForecast parseDirectOpenMeteo(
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

    final currentRainProb =
        startIdx < hProbs.length ? (_toInt(hProbs[startIdx]) ?? 0) : 0;

    final slots = <HourlyWeatherSlot>[];
    for (int i = startIdx; i < times.length && slots.length < 6; i++) {
      final tStr = times[i].toString();
      final hhmm = tStr.length >= 16 ? tStr.substring(11, 16) : tStr;
      final hCode =
          i < hCodes.length ? (_toInt(hCodes[i]) ?? weatherCode) : weatherCode;
      final desc = describeWmoCode(hCode);
      slots.add(
        HourlyWeatherSlot(
          time: hhmm,
          temperatureC:
              i < hTemps.length ? (_toDouble(hTemps[i]) ?? tempC) : tempC,
          precipitationProbability:
              i < hProbs.length ? (_toInt(hProbs[i]) ?? 0) : 0,
          weatherCode: hCode,
          conditionLabel: desc.label,
          iconKey: desc.iconKey,
        ),
      );
    }

    final desc = describeWmoCode(weatherCode);
    final rainWarning =
        currentRainProb >= 50 ||
        desc.iconKey == 'rain' ||
        desc.iconKey == 'storm';

    return StationWeatherForecast(
      stationCode: stationCode,
      stationName: stationName,
      latitude: latitude,
      longitude: longitude,
      temperatureC: tempC,
      apparentTempC: apparentC,
      humidity: humidity,
      windSpeedKmh: windKmh,
      precipitationProbability: currentRainProb,
      weatherCode: weatherCode,
      conditionLabel: desc.label,
      iconKey: desc.iconKey,
      rainWarning: rainWarning,
      hourlyPreview: slots,
      fetchedAt: DateTime.now(),
      fromCache: false,
    );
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

  static IconData iconForKey(String iconKey) {
    switch (iconKey) {
      case 'sunny':
        return Icons.wb_sunny_rounded;
      case 'partly_cloudy':
        return Icons.wb_cloudy_rounded;
      case 'rain':
        return Icons.umbrella_rounded;
      case 'storm':
        return Icons.thunderstorm_rounded;
      case 'fog':
        return Icons.foggy;
      default:
        return Icons.cloud_rounded;
    }
  }

  static Color accentColorForKey(String iconKey) {
    switch (iconKey) {
      case 'sunny':
        return const Color(0xFFF59E0B);
      case 'partly_cloudy':
        return const Color(0xFFF26716);
      case 'rain':
        return const Color(0xFF0284C7);
      case 'storm':
        return const Color(0xFF7C3AED);
      case 'fog':
        return const Color(0xFF64748B);
      default:
        return const Color(0xFF475569);
    }
  }
}

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

int? _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '');
}

