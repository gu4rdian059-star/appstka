import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:appstka/config/app_env.dart';
import 'package:appstka/forgot_password/forgot_password_screen.dart';
import 'package:appstka/forgot_password/verify_reset_otp_screen.dart';
import 'package:appstka/forgot_password/reset_new_password_screen.dart';
import 'package:appstka/services/auth_service.dart';
import 'package:appstka/services/brevo_notification_service.dart';
import 'package:appstka/services/remote_backend_service.dart';
import 'package:appstka/services/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> mockServerOtpByEmail = {};
  final Map<String, String> mockServerTokenByEmail = {};

  const String antiEnumMsg =
      'Jika email terdaftar di sistem TKA, kode OTP 6 digit telah dikirimkan ke kotak masuk Anda.';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    mockServerOtpByEmail.clear();
    mockServerTokenByEmail.clear();

    final mockClient = MockClient((http.Request req) async {
      final path = req.url.path;
      final body =
          req.body.isNotEmpty
              ? Map<String, dynamic>.from(jsonDecode(req.body) as Map)
              : <String, dynamic>{};

      if (path == '/api/auth/password-reset/request') {
        final email = body['email']?.toString().trim().toLowerCase() ?? '';
        if (email == 'penumpang@tka-rail.id' ||
            email == 'penumpang@tka.com' ||
            email == 'uji.widget@tka.id') {
          mockServerOtpByEmail[email] = '482910';
        }
        return http.Response(
          jsonEncode({'success': true, 'message': antiEnumMsg}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      if (path == '/api/auth/password-reset/verify-otp') {
        final email = body['email']?.toString().trim().toLowerCase() ?? '';
        final otp = body['otp']?.toString().trim() ?? '';
        final expectedOtp = mockServerOtpByEmail[email];
        if (expectedOtp != null && expectedOtp == otp) {
          mockServerOtpByEmail.remove(email); // One-time OTP consumption
          const issuedToken = 'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718';
          mockServerTokenByEmail[email] = issuedToken;
          return http.Response(
            jsonEncode({
              'success': true,
              'reset_token': issuedToken,
              'message': 'Kode OTP terverifikasi.',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Kode OTP yang Anda masukkan salah atau telah kedaluwarsa.',
          }),
          400,
          headers: {'content-type': 'application/json'},
        );
      }

      if (path == '/api/auth/password-reset/confirm') {
        final email = body['email']?.toString().trim().toLowerCase() ?? '';
        final token = body['reset_token']?.toString().trim() ?? '';
        final expectedToken = mockServerTokenByEmail[email];
        if (expectedToken != null && expectedToken == token) {
          mockServerTokenByEmail.remove(email); // One-time token consumption
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Kata sandi Anda berhasil diperbarui.',
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Token verifikasi tidak valid atau sudah digunakan.',
          }),
          400,
          headers: {'content-type': 'application/json'},
        );
      }

      if (path == '/brevo/v3/smtp/email') {
        return http.Response(
          jsonEncode({
            'success': true,
            'messageId': 'mock-brevo-msg-id',
            'message': 'Email transaksional berhasil dikirim.',
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }

      if (path == '/api/security/turnstile/verify') {
        // Pastikan header apikey & Authorization TIDAK pernah dikirim ke endpoint verify
        expect(req.headers.containsKey('apikey'), isFalse);
        expect(req.headers.containsKey('Authorization'), isFalse);
        return http.Response(
          jsonEncode({
            'verified': true,
            'message': 'Verifikasi Cloudflare Turnstile berhasil.',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }

      return http.Response(jsonEncode({'status': 'ok'}), 200);
    });

    RemoteBackendService.setHttpClientForTesting(mockClient);
  });

  tearDown(() {
    RemoteBackendService.setHttpClientForTesting(null);
  });

  group('Client Secret Boundary & AppEnv Verification', () {
    test('AppEnv strictly routes via Remote Backend without exposing public Supabase URL or API key', () async {
      await AppEnv.load();

      expect(AppEnv.remoteBackendUrl, isNotEmpty);
      expect(AppEnv.supabaseUrl, equals(AppEnv.remoteBackendUrl));
      expect(AppEnv.supabaseUrl.contains('supabase.co'), isFalse);
      expect(AppEnv.supabaseAnonKey, equals(AppEnv.gatewayProtectedClientKey));
      expect(AppEnv.supabaseAnonKey.startsWith('sb_publishable_'), isFalse);
      expect(AppEnv.supabaseAnonKey.startsWith('sb_secret_'), isFalse);
      expect(AppEnv.turnstileSiteKey, isNotEmpty);
      expect(AppEnv.brevoSenderName, isNotEmpty);

      // Pastikan Turnstile verify tidak mengirim header apikey maupun Authorization
      final verifyRes = await RemoteBackendService.verifyTurnstileToken(
        token: 'cf.turnstile.test.token',
        action: 'login',
      );
      expect(verifyRes.verified, isTrue);

      // Pastikan SessionService tidak pernah menyimpan password plaintext
      await SessionService.saveUserSession(
        name: 'Ferdy',
        emailOrPhone: 'ferdy@tkarail.id',
        password: 'RahasiaTidakBolehDisimpan123',
      );
      expect(await SessionService.getUserPassword(), isNull);
    });
  });

  group('Password Reset Validation & 3-Stage Server-Side OTP Lifecycle', () {
    test('returns generic Anti-Enumeration response (Opsi A) for any valid email format', () async {
      final resUnregistered = await AuthService.requestPasswordReset(
        'belum.terdaftar.99999@gmail.com',
      );
      expect(resUnregistered.success, isTrue);
      expect(resUnregistered.otpCode, isNull);
      expect(resUnregistered.message, equals(antiEnumMsg));

      final resRegistered = await AuthService.requestPasswordReset(
        'penumpang@tka-rail.id',
      );
      expect(resRegistered.success, isTrue);
      expect(resRegistered.message, equals(resUnregistered.message));
    });

    test('rejects invalid email format', () async {
      final res = await AuthService.requestPasswordReset('bukan-email');
      expect(res.success, isFalse);
      expect(res.otpCode, isNull);
    });

    test('2-stage verify OTP then resetPasswordWithOtp with one-time resetToken succeeds', () async {
      const email = 'penumpang@tka.com';
      const newPass = 'RahasiaBaru2026!';

      final reqRes = await AuthService.requestPasswordReset(email);
      expect(reqRes.success, isTrue);

      // 1. Wrong OTP fails
      final wrongVerify = await AuthService.verifyPasswordResetOtp(
        email: email,
        otp: '111111',
      );
      expect(wrongVerify.valid, isFalse);
      expect(wrongVerify.resetToken, isNull);

      // 2. Correct OTP succeeds & issues one-time resetToken
      final verifyRes = await AuthService.verifyPasswordResetOtp(
        email: email,
        otp: '482910',
      );
      expect(verifyRes.valid, isTrue);
      expect(verifyRes.resetToken, isNotNull);

      // 3. Invalid resetToken is rejected
      final invalidTokenRes = await AuthService.resetPasswordWithOtp(
        email: email,
        otp: '482910',
        newPassword: newPass,
        resetToken: 'token-palsu-tidak-sah',
      );
      expect(invalidTokenRes.success, isFalse);

      // 4. Valid resetToken succeeds
      final resetRes = await AuthService.resetPasswordWithOtp(
        email: email,
        otp: '482910',
        newPassword: newPass,
        resetToken: verifyRes.resetToken,
      );
      expect(resetRes.success, isTrue);

      // 5. Replay with the same resetToken is rejected (one-time use)
      final replayRes = await AuthService.resetPasswordWithOtp(
        email: email,
        otp: '482910',
        newPassword: 'PasswordLain999!',
        resetToken: verifyRes.resetToken,
      );
      expect(replayRes.success, isFalse);
    });
  });

  group('Forgot Password Separate Pages Widget Verification', () {
    testWidgets(
      'Halaman 1 menerima email dengan respons Anti-Enumeration (Opsi A) dan mengarahkan ke Halaman 2 (VerifyResetOtpScreen)',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(500, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(home: ForgotPasswordScreen()),
        );
        await tester.pump(const Duration(milliseconds: 900));

        expect(find.byKey(const Key('forgot_email_field')), findsOneWidget);
        expect(find.byKey(const Key('reset_otp_field')), findsNothing);
        expect(find.byKey(const Key('new_password_field')), findsNothing);

        await tester.enterText(
          find.byKey(const Key('forgot_email_field')),
          'uji.widget@tka.id',
        );
        await tester.ensureVisible(
          find.byKey(const Key('send_reset_otp_button')),
        );
        await tester.tap(find.byKey(const Key('send_reset_otp_button')));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byType(VerifyResetOtpScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Halaman 2 hanya menampilkan input OTP dan hanya berpindah ke Halaman 3 setelah OTP valid di Remote Backend',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(500, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const email = 'uji.widget@tka.id';
        const validOtp = '482910';
        await AuthService.requestPasswordReset(email);

        await tester.pumpWidget(
          const MaterialApp(home: VerifyResetOtpScreen(email: email)),
        );
        await tester.pump(const Duration(milliseconds: 800));

        expect(find.byKey(const Key('reset_otp_field')), findsOneWidget);
        expect(find.byKey(const Key('new_password_field')), findsNothing);
        expect(find.byKey(const Key('confirm_password_field')), findsNothing);

        // 1. Masukkan OTP SALAH -> tetap di VerifyResetOtpScreen
        await tester.enterText(
          find.byKey(const Key('reset_otp_field')),
          '000000',
        );
        await tester.ensureVisible(find.byKey(const Key('verify_otp_button')));
        await tester.tap(find.byKey(const Key('verify_otp_button')));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(ResetNewPasswordScreen), findsNothing);
        expect(find.byType(VerifyResetOtpScreen), findsOneWidget);

        // 2. Masukkan OTP VALID -> berpindah ke ResetNewPasswordScreen (Halaman 3)
        await tester.enterText(
          find.byKey(const Key('reset_otp_field')),
          validOtp,
        );
        await tester.ensureVisible(find.byKey(const Key('verify_otp_button')));
        await tester.tap(find.byKey(const Key('verify_otp_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ResetNewPasswordScreen), findsOneWidget);
        expect(find.byKey(const Key('new_password_field')), findsOneWidget);
        expect(find.byKey(const Key('confirm_password_field')), findsOneWidget);
        expect(find.byKey(const Key('reset_otp_field')), findsNothing);

        // 3. Uji ubah password baru di Halaman 3 -> tampilkan halaman sukses
        await tester.enterText(
          find.byKey(const Key('new_password_field')),
          'SandiBaruAman2026!',
        );
        await tester.enterText(
          find.byKey(const Key('confirm_password_field')),
          'SandiBaruAman2026!',
        );
        await tester.ensureVisible(
          find.byKey(const Key('save_new_password_button')),
        );
        await tester.tap(find.byKey(const Key('save_new_password_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kata Sandi Diperbarui!'), findsOneWidget);
        expect(find.byKey(const Key('back_to_login_button')), findsOneWidget);
      },
    );
  });

  group('Brevo Notification Service via Remote Dart Backend', () {
    test('sendTicketConfirmationEmail dispatches via RemoteBackendService without client API key', () async {
      final res = await BrevoNotificationService.sendTicketConfirmationEmail(
        recipientEmail: 'user@example.com',
        bookingCode: 'TKA-102938',
        trainName: 'KA Argo Bromo Anggrek',
        trainClass: 'Eksekutif',
        originStation: 'Gambir (GMR)',
        destStation: 'Surabaya Pasarturi (SBI)',
        travelDate: '30 Nov 2026',
        departureTime: '08:20 WIB',
        arrivalTime: '16:25 WIB',
        passengerName: 'User Demo',
        seatNumber: 'EKS-1 / 2A',
        totalAmount: 640000,
      );
      expect(res.success, isTrue);
      expect(res.messageId, equals('mock-brevo-msg-id'));
    });
  });
}
