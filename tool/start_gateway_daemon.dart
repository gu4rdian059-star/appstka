import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// ============================================================================
/// BACKGROUND SPAWNER UNTUK TKA REMOTE DART BACKEND (:8787)
/// ============================================================================
/// Menyalakan `remote_backend/bin/server.dart` di background untuk pengembangan lokal
/// tanpa memodifikasi `.git/hooks`.
Future<void> main(List<String> args) async {
  if (await _isBackendHealthy()) {
    stdout.writeln(
      '✅ TKA Remote Dart Backend sudah menyala di http://localhost:8787',
    );
    return;
  }

  final backendDir = Directory('remote_backend');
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
    if (await pubProc.exitCode != 0) {
      stderr.writeln('❌ Gagal menjalankan dart pub get di remote_backend/.');
      exitCode = 1;
      return;
    }
  }

  stdout.writeln(
    '🛡️  Menyalakan TKA Remote Dart Backend (:8787) di background...',
  );
  await Process.start(
    Platform.resolvedExecutable,
    ['run', 'bin/server.dart'],
    workingDirectory: backendDir.path,
    mode: ProcessStartMode.detached,
  );

  for (var i = 0; i < 60; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (await _isBackendHealthy()) {
      stdout.writeln(
        '✅ TKA Remote Dart Backend aktif di http://localhost:8787',
      );
      return;
    }
  }
}

Future<bool> _isBackendHealthy() async {
  final client =
      HttpClient()..connectionTimeout = const Duration(milliseconds: 700);
  try {
    final req = await client.getUrl(Uri.parse('http://localhost:8787/health'));
    final res = await req.close().timeout(const Duration(milliseconds: 700));
    if (res.statusCode == 200) {
      final text = await utf8.decodeStream(res);
      return text.contains('"status":"ok"');
    }
  } catch (_) {
  } finally {
    client.close(force: true);
  }
  return false;
}
