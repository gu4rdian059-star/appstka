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

  final process = await Process.start(
    Platform.resolvedExecutable,
    ['run', 'bin/server.dart', ...args],
    workingDirectory: backendDir.path,
    mode: ProcessStartMode.inheritStdio,
  );

  exitCode = await process.exitCode;
}
