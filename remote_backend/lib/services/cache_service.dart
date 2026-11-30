import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

class CachedHttpResponse {
  final int statusCode;
  final Uint8List bodyBytes;
  final String contentType;
  final Map<String, String> headers;
  final DateTime expiresAt;

  const CachedHttpResponse({
    required this.statusCode,
    required this.bodyBytes,
    required this.contentType,
    required this.headers,
    required this.expiresAt,
  });

  bool isExpired(DateTime now) => now.isAfter(expiresAt);
}

/// LRU + TTL Cache untuk data publik (`stations` 5 menit, `train_schedules` 2 menit)
/// dengan fitur Concurrent Request Coalescing dan proteksi Cache Poisoning.
class PublicCacheService {
  final int maxEntries;
  final LinkedHashMap<String, CachedHttpResponse> _store = LinkedHashMap();
  final Map<String, Future<CachedHttpResponse?>> _inFlight = {};

  PublicCacheService({this.maxEntries = 250});

  static const Duration stationsTtl = Duration(minutes: 5);
  static const Duration trainSchedulesTtl = Duration(minutes: 2);

  /// Menentukan TTL cache untuk path publik. Mengembalikan `null` jika path adalah data privat!
  static Duration? ttlForPath(String path) {
    if (path == '/rest/v1/stations') return stationsTtl;
    if (path == '/rest/v1/train_schedules') return trainSchedulesTtl;
    return null;
  }

  /// Membangun cache key yang sudah dinormalisasi dari path dan sorted query parameters.
  static String buildNormalizedKey(Uri uri) {
    final params =
        uri.queryParametersAll.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
    final normalizedQuery = params
        .map((e) {
          final sortedVals = [...e.value]..sort();
          return sortedVals
              .map(
                (v) =>
                    '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(v)}',
              )
              .join('&');
        })
        .join('&');
    return 'GET:${uri.path}?$normalizedQuery';
  }

  CachedHttpResponse? get(String key) {
    final now = DateTime.now();
    final existing = _store.remove(key);
    if (existing == null) return null;
    if (existing.isExpired(now)) {
      return null;
    }
    // Re-insert untuk memperbarui urutan LRU
    _store[key] = existing;
    return existing;
  }

  void set(String key, CachedHttpResponse value) {
    if (_store.containsKey(key)) {
      _store.remove(key);
    } else if (_store.length >= maxEntries && _store.isNotEmpty) {
      _store.remove(_store.keys.first);
    }
    _store[key] = value;
  }

  /// Coalescing concurrent requests: jika ada request identik yang sedang berjalan,
  /// tunggu hasil yang sama agar tidak membebani Supabase upstream.
  Future<CachedHttpResponse?> getOrFetch(
    String key,
    Future<CachedHttpResponse?> Function() fetcher,
  ) async {
    final cached = get(key);
    if (cached != null) return cached;

    final activeFuture = _inFlight[key];
    if (activeFuture != null) {
      return activeFuture;
    }

    final completer = Completer<CachedHttpResponse?>();
    _inFlight[key] = completer.future;

    try {
      final fetched = await fetcher();
      if (fetched != null && fetched.statusCode == 200) {
        set(key, fetched);
      }
      completer.complete(fetched);
      return fetched;
    } catch (e, st) {
      completer.completeError(e, st);
      rethrow;
    } finally {
      _inFlight.remove(key);
    }
  }

  void invalidatePrefix(String prefix) {
    _store.removeWhere((k, _) => k.startsWith(prefix));
  }

  void clear() {
    _store.clear();
  }

  int get length => _store.length;
}
