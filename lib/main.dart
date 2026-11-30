import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'config/app_env.dart';
import 'dashboard/dashboard_screen.dart';
import 'services/embedded_gateway_stub.dart'
    if (dart.library.io) 'services/embedded_gateway_io.dart';
import 'services/indonesia_time_service.dart';
import 'services/supabase_service.dart';
import 'splash_screen.dart';

void main() {
  const verboseLogs = bool.fromEnvironment('VERBOSE_LOGS', defaultValue: false);
  if (!verboseLogs) {
    // Nonaktifkan semua output debugPrint di Console agar data pembayaran, nomor VA,
    // email, kode booking, saldo, dan endpoint internal tidak pernah terekspos ke publik di Console browser.
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  runZoned(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await AppEnv.load();
      await EmbeddedGateway.ensureStarted();
      await IndonesiaTimeService.initialize();
      await SupabaseService.initialize();
      if (kIsWeb) {
        MapLibreMap.webLibrarySource = AppEnv.isGatewayReachable
            ? MapLibreJsSource.urls(
                scriptUrl: '${AppEnv.apiGatewayUrl}/api/map/lib/maplibre-gl.mjs',
                timeout: const Duration(seconds: 15),
              )
            : const MapLibreJsSource.cdn(
                timeout: Duration(seconds: 15),
              );
      }
      runApp(const MyApp());
    },
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) {
        if (verboseLogs) {
          parent.print(zone, line);
        }
      },
    ),
  );
}

/// Scroll behavior yang mengaktifkan drag dengan mouse, touch, trackpad, dan stylus di seluruh platform
/// serta menonaktifkan auto-Scrollbar bawaan Web yang memicu "The Scrollbar's ScrollController has no ScrollPosition attached".
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final oauthUser = SupabaseService.initialOAuthUserName;

    return MaterialApp(
      title: 'TKA - Tiket Kereta Api',
      debugShowCheckedModeBanner: false,
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF062056),
          primary: const Color(0xFF062056),
          secondary: const Color(0xFFF26716),
        ),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      // Jika kembali dari callback Google OAuth (?code=...), langsung masuk ke Beranda (DashboardScreen)
      home: oauthUser != null
          ? DashboardScreen(userName: oauthUser)
          : const SplashScreen(),
    );
  }
}
