import 'dart:io';

/// ============================================================================
/// TKA SECURE API GATEWAY LAUNCHER (DELEGASI KE REMOTE DART BACKEND)
/// ============================================================================
/// File ini telah dibersihkan sepenuhnya dari seluruh hardcoded/XOR secret
/// (`SUPABASE_SERVICE_ROLE_KEY`, `BREVO_API_KEY`, `MAPTILER_API_KEY`).
///
/// Seluruh logika server kini berada di package modular `remote_backend/`
/// (`remote_backend/bin/server.dart`) yang membaca konfigurasi dari `.env` server.
Future<void> main(List<String> args) async {
  final backendDir = Directory('remote_backend');
  if (!backendDir.existsSync()) {
    stderr.writeln(
      '❌ Folder "remote_backend/" tidak ditemukan. Pastikan Anda menjalankan perintah dari root project appstka.',
    );
    exitCode = 1;
    return;
  }

  final pkgConfig = File('${backendDir.path}/.dart_tool/package_config.json');
  final needsPubGet =
      !pkgConfig.existsSync() ||
      !pkgConfig.readAsStringSync().contains('tka_remote_backend');
  if (needsPubGet) {
    stdout.writeln('📦 Menyiapkan dependensi remote_backend (dart pub get)...');
    final pubProc = await Process.start(
      Platform.resolvedExecutable,
      ['pub', 'get'],
      workingDirectory: backendDir.path,
      mode: ProcessStartMode.inheritStdio,
    );
    final pubExit = await pubProc.exitCode;
    if (pubExit != 0) {
      stderr.writeln('❌ Gagal menjalankan dart pub get di remote_backend/.');
      exitCode = pubExit;
      return;
    }
  }

  final process = await Process.start(
    Platform.resolvedExecutable,
    ['run', 'bin/server.dart', ...args],
    workingDirectory: backendDir.path,
    mode: ProcessStartMode.inheritStdio,
  );

  exitCode = await process.exitCode;
}
