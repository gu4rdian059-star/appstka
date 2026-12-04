import 'dart:async';
import 'dart:io';

import 'package:tka_remote_backend/remote_backend.dart';

Future<void> main(List<String> args) async {
  const logger = SafeLogger();

  late final AppConfig config;
  try {
    config = AppConfig.load(
      dotEnvPaths: const ['.env', '../.env', 'remote_backend/.env'],
    );
  } on ConfigurationException catch (e) {
    logger.error(
      'Gagal memulai TKA Remote Dart Backend: ${e.message}',
      errorCategory: e.errorCode,
    );
    exitCode = 1;
    return;
  } catch (e) {
    logger.error(
      'Kesalahan tidak terduga saat memuat konfigurasi environment.',
      errorCategory: 'STARTUP_FAILURE',
      context: {'error': e.toString()},
    );
    exitCode = 1;
    return;
  }

  if (config.isDevelopment && config.supabaseSecretKey.isEmpty) {
    logger.warn(
      'SUPABASE_SECRET_KEY belum diisi di .env. Gateway Auth, Database RLS, Maps, dan Turnstile tetap berjalan di :${config.port}, namun fitur Admin Password Reset membutuhkan file .env lengkap.',
      context: const {'category': 'DEV_OPTIONAL_SECRET_MISSING'},
    );
  }

  final server = TkaRemoteBackendServer(config: config, logger: logger);

  try {
    await server.start();
  } catch (e) {
    logger.error(
      'Gagal melakukan bind HttpServer pada ${config.host}:${config.port}',
      errorCategory: 'BIND_FAILED',
      context: {'error': e.toString()},
    );
    exitCode = 1;
    return;
  }

  Future<void> handleShutdown(ProcessSignal signal) async {
    logger.info(
      'Menerima sinyal ${signal.toString()}, menghentikan TKA Remote Dart Backend secara aman...',
    );
    await server.stop();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(handleShutdown);
  if (!Platform.isWindows) {
    ProcessSignal.sigterm.watch().listen(handleShutdown);
  }
}
