import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:tka_remote_backend/remote_backend.dart';

void main() {
  late TkaRemoteBackendServer server;
  late String baseUrl;
  String? lastGeneratedOtp;

  // Melacak request terakhir yang diteruskan ke mock upstream Supabase untuk verifikasi RLS
  http.BaseRequest? lastUpstreamSupabaseRequest;
  String? lastUpstreamBodyText;
  bool simulateBrevoFailure = false;
  bool simulateUpstreamTimeout = false;

  const String testPublishableKey = 'sb_publishable_test_key_12345';
  const String testSecretKey = 'sb_secret_test_service_role_key_67890';
  const String validUserJwt =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1c2VyLTEyMyIsImVtYWlsIjoidGVyZGFmdGFyQHRrYXJhaWwuaWQiLCJyb2xlIjoiYXV0aGVudGljYXRlZCJ9.signature';
  const String expiredUserJwt =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJ1c2VyLWV4cCIsImVtYWlsIjoiZXhwQHRrYXJhaWwuaWQiLCJyb2xlIjoiYXV0aGVudGljYXRlZCJ9.expired';

  final testConfig = AppConfig(
    environment: AppEnvironment.development,
    host: '127.0.0.1',
    port: 0,
    allowedOrigins: const ['http://localhost:5500'],
    supabaseUrl: 'https://example-project.supabase.co',
    supabasePublishableKey: testPublishableKey,
    supabaseSecretKey: testSecretKey,
    brevoApiKey: 'xkeysib-test-valid-mock-key-for-unit-tests',
    brevoSenderEmail: 'noreply@tkarail.id',
    brevoSenderName: 'TKA Rail Official',
    turnstileSecretKey: AppConfig.cloudflareAlwaysPassTestSecret,
    turnstileExpectedHostname: '',
    maptilerApiKey: '',
    maptilerStyleUrl: '',
    otpHashPepper: 'test-pepper-secret-minimum-32-characters-long',
  );

  http.Client createMockUpstreamClient() {
    return MockClient((http.Request req) async {
      if (simulateUpstreamTimeout) {
        throw TimeoutException('Upstream connection timed out');
      }

      final host = req.url.host;
      final path = req.url.path;

      // 1. Mock Cloudflare Turnstile Siteverify
      if (host == 'challenges.cloudflare.com') {
        final bodyStr = req.body;
        if (bodyStr.contains('invalid-turnstile-token')) {
          return http.Response(
            jsonEncode({
              'success': false,
              'error-codes': ['invalid-input-response'],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({'success': true, 'hostname': 'localhost'}),
          200,
        );
      }

      // 2a. Mock Open-Meteo Forecast GET API
      if (host == 'api.open-meteo.com') {
        return http.Response(
          jsonEncode({
            'current': {
              'time': '2026-12-04T09:00',
              'temperature_2m': 29.4,
              'relative_humidity_2m': 72,
              'apparent_temperature': 32.1,
              'weather_code': 61,
              'wind_speed_10m': 11.2,
            },
            'hourly': {
              'time': [
                '2026-12-04T09:00',
                '2026-12-04T10:00',
                '2026-12-04T11:00',
              ],
              'temperature_2m': [29.4, 30.0, 28.5],
              'precipitation_probability': [65, 70, 40],
              'weather_code': [61, 63, 2],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      // 2. Mock Brevo Transactional Email API
      if (host == 'api.brevo.com') {
        if (simulateBrevoFailure) {
          return http.Response(
            jsonEncode({'code': 'internal_error', 'message': 'Brevo error'}),
            500,
          );
        }
        return http.Response(
          jsonEncode({'messageId': '<mock-brevo-123@tkarail.id>'}),
          201,
          headers: {'content-type': 'application/json'},
        );
      }

      // 3. Mock Supabase Upstream (Auth, PostgREST, Storage)
      lastUpstreamSupabaseRequest = req;
      lastUpstreamBodyText = utf8.decode(req.bodyBytes, allowMalformed: true);

      // Validasi JWT (/auth/v1/user)
      if (path == '/auth/v1/user') {
        final authHeader = req.headers['Authorization'] ?? '';
        if (authHeader == 'Bearer $validUserJwt') {
          return http.Response(
            jsonEncode({
              'id': '9154de6e-733f-4450-9543-79270237da12',
              'email': 'terdaftar@tkarail.id',
              'role': 'authenticated',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({'message': 'Invalid or expired JWT token'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }

      // Mock PostgREST /rest/v1/stations
      if (path == '/rest/v1/stations') {
        return http.Response(
          jsonEncode([
            {'code': 'GMR', 'name': 'Gambir', 'city': 'Jakarta'},
            {'code': 'SBI', 'name': 'Surabaya Pasarturi', 'city': 'Surabaya'},
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      // Mock PostgREST /rest/v1/users
      if (path == '/rest/v1/users') {
        return http.Response(
          jsonEncode([
            {
              'id': '9154de6e-733f-4450-9543-79270237da12',
              'email': 'terdaftar@tkarail.id',
              'full_name': 'Ferdy Penumpang',
            },
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      // Mock PostgREST /rest/v1/bookings
      if (path == '/rest/v1/bookings') {
        return http.Response(
          jsonEncode([
            {'booking_code': 'TKA-889900', 'status': 'LUNAS'},
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      // Mock Storage Upload /storage/v1/object/*
      if (path.startsWith('/storage/v1/object/')) {
        return http.Response(
          jsonEncode({'Key': path, 'Id': 'storage-obj-1'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      return http.Response(
        jsonEncode({'ok': true}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
  }

  setUp(() async {
    lastGeneratedOtp = null;
    lastUpstreamSupabaseRequest = null;
    lastUpstreamBodyText = null;
    simulateBrevoFailure = false;
    simulateUpstreamTimeout = false;

    server = TkaRemoteBackendServer(
      config: testConfig,
      logger: const SafeLogger(silent: true),
      httpClient: createMockUpstreamClient(),
      rateLimitMiddleware: RateLimitMiddleware(
        authLimitPerMinute: 40,
        passwordResetLimitPerMinute: 10,
        emailLimitPerMinute: 15,
        turnstileLimitPerMinute: 5,
        dataApiLimitPerMinute: 300,
      ),
      requestValidationMiddleware: const RequestValidationMiddleware(
        maxJsonBodyBytes: 4096, // 4 KB untuk kemudahan uji batas ukuran payload
        maxStorageUploadBytes: 64 * 1024,
      ),
      customUserExistsResolver: (email) => email == 'terdaftar@tkarail.id',
      customPasswordUpdater: (email, newPass) async => true,
      onOtpGeneratedForTest: (email, otp) {
        lastGeneratedOtp = otp;
      },
    );
    final httpServer = await server.start(shared: false);
    baseUrl = 'http://127.0.0.1:${httpServer.port}';
  });

  tearDown(() async {
    await server.stop(force: true);
  });

  Future<({int status, Map<String, dynamic> json, HttpHeaders headers})>
      sendJsonRequest({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final client = HttpClient();
    try {
      final req = await client.openUrl(method, Uri.parse('$baseUrl$path'));
      req.followRedirects = false;
      req.headers.contentType = ContentType.json;
      headers?.forEach((k, v) => req.headers.set(k, v));
      if (body != null) {
        req.write(jsonEncode(body));
      }
      final res = await req.close();
      final text = await res.transform(utf8.decoder).join();
      Map<String, dynamic> decoded = {};
      if (text.isNotEmpty) {
        final raw = jsonDecode(text);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        } else if (raw is List) {
          decoded = {'items': raw};
        }
      }
      return (status: res.statusCode, json: decoded, headers: res.headers);
    } finally {
      client.close(force: true);
    }
  }

  group('1. Health Check & Environment Startup Validation', () {
    test('Liveness (/health) and Readiness (/api/health) succeed and never leak secrets', () async {
      final live = await sendJsonRequest(method: 'GET', path: '/health');
      expect(live.status, equals(200));
      expect(live.json['status'], equals('ok'));
      expect(live.json['service'], equals('tka-remote-dart-backend'));
      expect(jsonEncode(live.json).contains(testSecretKey), isFalse);

      final ready = await sendJsonRequest(
        method: 'GET',
        path: '/api/health?deep=true',
      );
      expect(ready.status, equals(200));
      expect(ready.json['status'], equals('ready'));
      expect(ready.json['dependencies']['supabase_reachable'], isTrue);
    });

    test('AppConfig.load fails safely when critical variables are missing or invalid in production', () {
      expect(
        () => AppConfig.load(
          dotEnvPaths: const [],
          overrides: {
            'ENVIRONMENT': 'production',
            'SUPABASE_URL': 'https://example.supabase.co',
            'SUPABASE_PUBLISHABLE_KEY': 'sb_publishable_1',
            'SUPABASE_SECRET_KEY': 'sb_secret_1',
            'BREVO_API_KEY': 'xkeysib-1',
            'OTP_HASH_PEPPER': '12345678901234567890',
            // Testing secret key must be rejected in production!
            'TURNSTILE_SECRET_KEY': AppConfig.cloudflareAlwaysPassTestSecret,
          },
        ),
        throwsA(isA<ConfigurationException>()),
      );

      // Di mode development tanpa file .env (fresh git pull), backend tetap menyala
      // dengan nilai publik non-rahasia tanpa pernah menyertakan secret key hardcoded.
      final devFallbackConfig = AppConfig.load(
        dotEnvPaths: const [],
        overrides: const {'ENVIRONMENT': 'development'},
      );
      expect(devFallbackConfig.isDevelopment, isTrue);
      expect(devFallbackConfig.supabaseUrl, isNotEmpty);
      expect(devFallbackConfig.supabasePublishableKey, isNotEmpty);
      expect(devFallbackConfig.supabaseSecretKey, isEmpty);
    });
  });

  group('2. Authentication, OAuth, Invalid Token, Expired Token & Unauthorized Requests', () {
    test('OAuth /auth/v1/authorize preserves PKCE parameters and redirects cleanly', () async {
      final res = await sendJsonRequest(
        method: 'GET',
        path:
            '/auth/v1/authorize?provider=google&redirect_to=http://localhost:5500&code_challenge=abc123pkce&code_challenge_method=s256',
      );
      expect(res.status, equals(302));
      final location = res.headers.value('location') ?? '';
      expect(location, contains('https://example-project.supabase.co/auth/v1/authorize'));
      expect(location, contains('code_challenge=abc123pkce'));
    });

    test('Direct client access to /auth/v1/admin/* is strictly blocked (403)', () async {
      final res = await sendJsonRequest(
        method: 'GET',
        path: '/auth/v1/admin/users',
      );
      expect(res.status, equals(403));
    });

    test('Invalid token and expired token are rejected (401) on protected routes', () async {
      // Tanpa token pada DELETE /rest/v1/bookings -> 401
      final noAuth = await sendJsonRequest(
        method: 'DELETE',
        path: '/rest/v1/bookings?booking_code=eq.TKA-889900',
      );
      expect(noAuth.status, equals(401));

      // Expired JWT token pada DELETE /rest/v1/bookings -> 401
      final expiredAuth = await sendJsonRequest(
        method: 'DELETE',
        path: '/rest/v1/bookings?booking_code=eq.TKA-889900',
        headers: {'Authorization': 'Bearer $expiredUserJwt'},
      );
      expect(expiredAuth.status, equals(401));

      // Valid JWT token pada DELETE /rest/v1/bookings -> 200 OK
      final validAuth = await sendJsonRequest(
        method: 'DELETE',
        path: '/rest/v1/bookings?booking_code=eq.TKA-889900',
        headers: {'Authorization': 'Bearer $validUserJwt'},
      );
      expect(validAuth.status, equals(200));
    });
  });

  group('3. Database CRUD, RLS Preservation & Public Caching', () {
    test('Preserves User JWT for RLS and NEVER substitutes SUPABASE_SECRET_KEY on /rest/v1/*', () async {
      // 1. Anonymous request (tanpa JWT user) -> upstream wajib memakai Publishable Key, BUKAN Secret Key!
      await sendJsonRequest(method: 'GET', path: '/rest/v1/users');
      expect(lastUpstreamSupabaseRequest, isNotNull);
      expect(
        lastUpstreamSupabaseRequest!.headers['apikey'],
        equals(testPublishableKey),
      );
      expect(
        lastUpstreamSupabaseRequest!.headers['Authorization'],
        equals('Bearer $testPublishableKey'),
      );
      expect(
        lastUpstreamSupabaseRequest!.headers['Authorization'],
        isNot(contains(testSecretKey)),
      );

      // 2. Authenticated user request -> upstream wajib menerima JWT user asli
      await sendJsonRequest(
        method: 'GET',
        path: '/rest/v1/bookings',
        headers: {'Authorization': 'Bearer $validUserJwt'},
      );
      expect(
        lastUpstreamSupabaseRequest!.headers['apikey'],
        equals(testPublishableKey),
      );
      expect(
        lastUpstreamSupabaseRequest!.headers['Authorization'],
        equals('Bearer $validUserJwt'),
      );
    });

    test('Public cache caches stations (MISS then HIT) and never caches private user tables', () async {
      final firstStations = await sendJsonRequest(
        method: 'GET',
        path: '/rest/v1/stations?select=code,name',
      );
      expect(firstStations.status, equals(200));
      expect(firstStations.headers.value('x-tka-cache'), equals('MISS'));

      final secondStations = await sendJsonRequest(
        method: 'GET',
        path: '/rest/v1/stations?select=code,name',
      );
      expect(secondStations.status, equals(200));
      expect(secondStations.headers.value('x-tka-cache'), equals('HIT'));

      // Tabel privat `users` tidak boleh pernah memiliki header X-TKA-Cache HIT
      final userReq1 = await sendJsonRequest(
        method: 'GET',
        path: '/rest/v1/users?email=eq.terdaftar@tkarail.id',
      );
      final userReq2 = await sendJsonRequest(
        method: 'GET',
        path: '/rest/v1/users?email=eq.terdaftar@tkarail.id',
      );
      expect(userReq1.headers.value('x-tka-cache'), isNull);
      expect(userReq2.headers.value('x-tka-cache'), isNull);
    });

    test('Strips forbidden password/unlisted columns from POST/PATCH /rest/v1/users', () async {
      await sendJsonRequest(
        method: 'PATCH',
        path: '/rest/v1/users?email=eq.terdaftar@tkarail.id',
        headers: {'Authorization': 'Bearer $validUserJwt'},
        body: {
          'full_name': 'Ferdy Baru',
          'password': 'JanganPernahTersimpanDiPublicUsers',
          'hacker_injected_column': 'evil',
        },
      );
      expect(lastUpstreamBodyText, isNotNull);
      final sentJson = jsonDecode(lastUpstreamBodyText!) as Map<String, dynamic>;
      expect(sentJson['full_name'], equals('Ferdy Baru'));
      expect(sentJson.containsKey('password'), isFalse);
      expect(sentJson.containsKey('hacker_injected_column'), isFalse);
    });
  });

  group('4. Password Reset OTP Security (Brute-Force, Reuse, Expiry)', () {
    test('Blocks brute-force after 5 wrong OTP attempts and invalidates OTP', () async {
      await sendJsonRequest(
        method: 'POST',
        path: '/api/auth/password-reset/request',
        body: {'email': 'terdaftar@tkarail.id'},
      );
      final actualOtp = lastGeneratedOtp!;

      // 4 kali percobaan salah -> 400 Bad Request
      for (var i = 1; i <= 4; i++) {
        final wrong = await sendJsonRequest(
          method: 'POST',
          path: '/api/auth/password-reset/verify-otp',
          body: {'email': 'terdaftar@tkarail.id', 'otp': '00000$i'},
        );
        expect(wrong.status, equals(400));
      }

      // Percobaan ke-5 salah -> 429 RateLimited & sesi OTP langsung dihapus!
      final fifthWrong = await sendJsonRequest(
        method: 'POST',
        path: '/api/auth/password-reset/verify-otp',
        body: {'email': 'terdaftar@tkarail.id', 'otp': '000005'},
      );
      expect(fifthWrong.status, equals(429));

      // Meskipun setelah itu mengirim OTP yang benar, harus ditolak karena sesi OTP sudah hangus
      final afterLockout = await sendJsonRequest(
        method: 'POST',
        path: '/api/auth/password-reset/verify-otp',
        body: {'email': 'terdaftar@tkarail.id', 'otp': actualOtp},
      );
      expect(afterLockout.status, equals(400));
    });

    test('Prevents OTP reuse after successful verification', () async {
      await sendJsonRequest(
        method: 'POST',
        path: '/api/auth/password-reset/request',
        body: {'email': 'terdaftar@tkarail.id'},
      );
      final actualOtp = lastGeneratedOtp!;

      final firstVerify = await sendJsonRequest(
        method: 'POST',
        path: '/api/auth/password-reset/verify-otp',
        body: {'email': 'terdaftar@tkarail.id', 'otp': actualOtp},
      );
      expect(firstVerify.status, equals(200));

      // Verifikasi kedua dengan OTP yang sama wajib ditolak (One-Time Use)
      final secondVerify = await sendJsonRequest(
        method: 'POST',
        path: '/api/auth/password-reset/verify-otp',
        body: {'email': 'terdaftar@tkarail.id', 'otp': actualOtp},
      );
      expect(secondVerify.status, equals(400));
    });
  });

  group('5. Brevo Email Security, Idempotency & Failure Handling', () {
    test('Rejects non-TKA arbitrary email subjects and HTML script injection', () async {
      final spamAttempt = await sendJsonRequest(
        method: 'POST',
        path: '/brevo/v3/smtp/email',
        body: {
          'to': [
            {'email': 'korban@example.com', 'name': 'Korban'},
          ],
          'subject': 'Hadiah Lotre Palsu Tanpa Tag TKA',
          'htmlContent': '<p>Halo</p>',
        },
      );
      expect(spamAttempt.status, equals(403));

      final xssAttempt = await sendJsonRequest(
        method: 'POST',
        path: '/brevo/v3/smtp/email',
        body: {
          'to': [
            {'email': 'terdaftar@tkarail.id', 'name': 'Ferdy'},
          ],
          'subject': '[TKA Rail] E-Ticket Anda',
          'htmlContent': '<script>alert(1)</script>',
        },
      );
      expect(xssAttempt.status, equals(400));
    });

    test('Deduplicates identical email with idempotency key and handles Brevo 500 safely', () async {
      final firstSend = await sendJsonRequest(
        method: 'POST',
        path: '/brevo/v3/smtp/email',
        headers: {'X-Idempotency-Key': 'booking-TKA-777'},
        body: {
          'to': [
            {'email': 'terdaftar@tkarail.id', 'name': 'Ferdy'},
          ],
          'subject': '[TKA Rail] E-Ticket TKA-777',
          'htmlContent': '<p>Tiket resmi Anda</p>',
        },
      );
      expect(firstSend.status, equals(201));
      expect(firstSend.json['deduplicated'], isFalse);

      final duplicateSend = await sendJsonRequest(
        method: 'POST',
        path: '/brevo/v3/smtp/email',
        headers: {'X-Idempotency-Key': 'booking-TKA-777'},
        body: {
          'to': [
            {'email': 'terdaftar@tkarail.id', 'name': 'Ferdy'},
          ],
          'subject': '[TKA Rail] E-Ticket TKA-777',
          'htmlContent': '<p>Tiket resmi Anda</p>',
        },
      );
      expect(duplicateSend.status, equals(201));
      expect(duplicateSend.json['deduplicated'], isTrue);

      // Simulasikan kegagalan Brevo 500 untuk email baru -> harus mengembalikan 502 tanpa bocor API key
      simulateBrevoFailure = true;
      final failedSend = await sendJsonRequest(
        method: 'POST',
        path: '/brevo/v3/smtp/email',
        headers: {'X-Idempotency-Key': 'booking-TKA-999-fail'},
        body: {
          'to': [
            {'email': 'terdaftar@tkarail.id', 'name': 'Ferdy'},
          ],
          'subject': '[TKA Rail] E-Ticket TKA-999',
          'htmlContent': '<p>Tiket resmi Anda</p>',
        },
      );
      expect(failedSend.status, equals(502));
      expect(jsonEncode(failedSend.json).contains('xkeysib-'), isFalse);
    });
  });

  group('6. Turnstile Invalid Token, Replay Protection & Rate Limiting', () {
    test('Rejects invalid Turnstile token, prevents token replay, and enforces rate limit', () async {
      final invalidRes = await sendJsonRequest(
        method: 'POST',
        path: '/api/security/turnstile/verify',
        body: {'token': 'invalid-turnstile-token'},
      );
      expect(invalidRes.status, equals(400));
      expect(invalidRes.json['verified'], isFalse);

      // Token valid pertama kali -> 200 OK
      final validRes = await sendJsonRequest(
        method: 'POST',
        path: '/api/security/turnstile/verify',
        body: {'token': 'valid-turnstile-challenge-token-001'},
      );
      expect(validRes.status, equals(200));
      expect(validRes.json['verified'], isTrue);

      // Replay token yang sama kedua kali -> 400 Bad Request (timeout-or-duplicate)
      final replayRes = await sendJsonRequest(
        method: 'POST',
        path: '/api/security/turnstile/verify',
        body: {'token': 'valid-turnstile-challenge-token-001'},
      );
      expect(replayRes.status, equals(400));
      expect(replayRes.json['verified'], isFalse);

      // Habiskan sisa kuota rate limit Turnstile (5 req/menit pada test ini)
      await sendJsonRequest(
        method: 'POST',
        path: '/api/security/turnstile/verify',
        body: {'token': 'valid-turnstile-challenge-token-002'},
      );
      await sendJsonRequest(
        method: 'POST',
        path: '/api/security/turnstile/verify',
        body: {'token': 'valid-turnstile-challenge-token-003'},
      );
      final rateLimitedRes = await sendJsonRequest(
        method: 'POST',
        path: '/api/security/turnstile/verify',
        body: {'token': 'valid-turnstile-challenge-token-004'},
      );
      expect(rateLimitedRes.status, equals(429));
      expect(rateLimitedRes.headers.value('retry-after'), equals('60'));
    });
  });

  group('7. Request Size Limit, Storage Authorization, WebSocket & Upstream Timeout', () {
    test('Enforces request size limit (413 Payload Too Large)', () async {
      final hugeString = 'A' * 6000; // Melebihi batas test 4096 bytes
      final res = await sendJsonRequest(
        method: 'POST',
        path: '/rest/v1/users',
        body: {'full_name': hugeString},
      );
      expect(res.status, equals(413));
    });

    test('Enforces Storage authentication, bucket allowlist, and MIME validation', () async {
      // 1. Tanpa JWT user -> 401 Unauthorized
      final unauthUpload = await sendJsonRequest(
        method: 'POST',
        path: '/storage/v1/object/tickets-qr/TKA-123.png',
        body: {'dummy': 'data'},
      );
      expect(unauthUpload.status, equals(401));

      // 2. Bucket ilegal dengan JWT valid -> 403 Forbidden
      final badBucket = await sendJsonRequest(
        method: 'POST',
        path: '/storage/v1/object/private-backups/dump.sql',
        headers: {'Authorization': 'Bearer $validUserJwt'},
        body: {'dummy': 'data'},
      );
      expect(badBucket.status, equals(403));

      // 3. Upload gambar PNG valid dengan JWT valid -> 200 OK
      final client = HttpClient();
      final req = await client.postUrl(
        Uri.parse('$baseUrl/storage/v1/object/tickets-qr/TKA-123.png'),
      );
      req.headers.set('Authorization', 'Bearer $validUserJwt');
      req.headers.contentType = ContentType('image', 'png');
      req.add([137, 80, 78, 71, 13, 10, 26, 10]);
      final res = await req.close();
      expect(res.statusCode, equals(200));
      client.close(force: true);
    });

    test('Realtime endpoint requires WebSocket Upgrade (426) on standard HTTP request', () async {
      final res = await sendJsonRequest(
        method: 'GET',
        path: '/realtime/v1/websocket',
      );
      expect(res.status, equals(HttpStatus.upgradeRequired));
    });

    test('Handles upstream network timeout gracefully without crashing server', () async {
      simulateUpstreamTimeout = true;
      final res = await sendJsonRequest(
        method: 'GET',
        path: '/rest/v1/users',
      );
      expect(res.status, equals(500));
      expect(res.json['error'], equals('INTERNAL_SERVER_ERROR'));
    });
  });

  group('8. Station Weather Open-Meteo Proxy & Cache', () {
    test('Rejects invalid coordinates with 400 BAD_REQUEST', () async {
      final bad = await sendJsonRequest(
        method: 'GET',
        path: '/api/weather?lat=999&lng=106.8',
      );
      expect(bad.status, equals(400));
    });

    test('GET /api/weather normalizes Open-Meteo forecast and caches (MISS then HIT)', () async {
      final first = await sendJsonRequest(
        method: 'GET',
        path: '/api/weather?lat=-6.1767&lng=106.8307&station_code=GMR&station_name=Gambir',
      );
      expect(first.status, equals(200));
      expect(first.headers['x-tka-cache'], equals(['MISS']));
      expect(first.json['success'], isTrue);
      expect(first.json['station_code'], equals('GMR'));
      expect(first.json['condition_label'], equals('Hujan Ringan'));
      expect(first.json['rain_warning'], isTrue);
      expect((first.json['hourly_preview'] as List).length, equals(3));

      final second = await sendJsonRequest(
        method: 'GET',
        path: '/api/weather?lat=-6.1767&lng=106.8307&station_code=GMR&station_name=Gambir',
      );
      expect(second.status, equals(200));
      expect(second.headers['x-tka-cache'], equals(['HIT']));
      expect(second.json['from_cache'], isTrue);
    });
  });
}
