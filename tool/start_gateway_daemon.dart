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

  stdout.writeln(
    '🛡️  Menyalakan TKA Remote Dart Backend (:8787) di background...',
  );
  await Process.start(
    Platform.resolvedExecutable,
    ['run', 'bin/server.dart'],
    workingDirectory: 'remote_backend',
    mode: ProcessStartMode.detached,
  );

  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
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
