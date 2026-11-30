import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// ============================================================================
/// AUTO-DAEMON SPAWNER UNTUK TKA SECURE API GATEWAY (:8787)
/// ============================================================================
/// 1. Mengecek apakah `http://localhost:8787/health` sudah aktif.
/// 2. Jika belum aktif, menyalakan `tool/secure_api_gateway.dart` dalam mode
///    `ProcessStartMode.detached` (daemon background mandiri yang tetap hidup
///    meskipun terminal ditutup).
/// 3. Memasang Git Hook otomatis (`.git/hooks/post-merge` & `post-checkout`)
///    agar setiap kali developer melakukan `git pull`, Gateway otomatis menyala!
Future<void> main(List<String> args) async {
  await installGitPullHooks();

  if (await _isGatewayHealthy()) {
    stdout.writeln('✅ TKA Secure API Gateway sudah menyala di http://localhost:8787');
    return;
  }

  stdout.writeln('🛡️  Menyalakan TKA Secure API Gateway (:8787) secara otomatis di background...');
  await Process.start(
    Platform.resolvedExecutable,
    ['run', 'tool/secure_api_gateway.dart'],
    mode: ProcessStartMode.detached,
  );

  for (int i = 0; i < 20; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (await _isGatewayHealthy()) {
      stdout.writeln('✅ TKA Secure API Gateway aktif otomatis di http://localhost:8787');
      return;
    }
  }
}

Future<bool> _isGatewayHealthy() async {
  final client = HttpClient()..connectionTimeout = const Duration(milliseconds: 700);
  try {
    final req = await client.getUrl(Uri.parse('http://localhost:8787/health'));
    final res = await req.close().timeout(const Duration(milliseconds: 700));
    if (res.statusCode == 200) {
      final text = await utf8.decodeStream(res);
      return text.contains('TKA Secure API Gateway');
    }
  } catch (_) {
  } finally {
    client.close(force: true);
  }
  return false;
}

/// Memasang Git Hook (`post-merge` & `post-checkout`) agar setiap kali `git pull` dijalankan,
/// Gateway `:8787` otomatis menyala di background tanpa perlu diketik manual.
Future<void> installGitPullHooks() async {
  try {
    for (final gitDirPath in ['.git', '../.git']) {
      final hooksDir = Directory('$gitDirPath/hooks');
      if (await Directory(gitDirPath).exists()) {
        if (!await hooksDir.exists()) {
          await hooksDir.create(recursive: true);
        }
        const hookScript = '''#!/bin/sh
# Auto-start TKA Secure API Gateway (:8787) setiap selesai git pull / git checkout
if command -v dart >/dev/null 2>&1; then
  dart run tool/start_gateway_daemon.dart >/dev/null 2>&1 &
fi
exit 0
''';
        for (final hookName in ['post-merge', 'post-checkout']) {
          final hookFile = File('${hooksDir.path}/$hookName');
          await hookFile.writeAsString(hookScript);
          if (!Platform.isWindows) {
            await Process.run('chmod', ['+x', hookFile.path]);
          }
        }
        break;
      }
    }
  } catch (_) {}
}

