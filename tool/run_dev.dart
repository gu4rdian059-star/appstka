import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// ============================================================================
/// TKA DEV LAUNCHER (REMOTE DART BACKEND :8787 + FLUTTER :5500)
/// ============================================================================
/// Menjalankan `remote_backend/bin/server.dart` terlebih dahulu, memverifikasi
/// readiness `/health`, lalu menjalankan aplikasi Flutter client.
Future<void> main(List<String> args) async {
  stdout.writeln('================================================================');
  stdout.writeln('🚀 TKA DEV LAUNCHER — Menyiapkan Remote Dart Backend (:8787)...');
  stdout.writeln('================================================================');

  Process? backendProc;
  final alreadyUp = await _isBackendHealthy();
  if (alreadyUp) {
    stdout.writeln('✅ TKA Remote Dart Backend sudah aktif di http://localhost:8787');
  } else {
    final dotDartTool = Directory('remote_backend/.dart_tool');
    if (!dotDartTool.existsSync()) {
      stdout.writeln('📦 Menyiapkan dependensi remote_backend (dart pub get)...');
      final pubGetRes = await Process.run(
        Platform.resolvedExecutable,
        ['pub', 'get'],
        workingDirectory: 'remote_backend',
        runInShell: Platform.isWindows,
      );
      if (pubGetRes.exitCode != 0) {
        stderr.writeln('⚠️ Catatan dart pub get: ${pubGetRes.stderr}');
      }
    }

    stdout.writeln('🛡️  Menyalakan TKA Remote Dart Backend (remote_backend/bin/server.dart)...');
    backendProc = await Process.start(
      Platform.resolvedExecutable,
      ['run', 'bin/server.dart'],
      workingDirectory: 'remote_backend',
      mode: ProcessStartMode.normal,
    );
    backendProc.stdout.transform(utf8.decoder).listen((data) {
      stdout.write('[RemoteBackend] $data');
    });
    backendProc.stderr.transform(utf8.decoder).listen((data) {
      stderr.write('[RemoteBackend] $data');
    });

    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (await _isBackendHealthy()) {
        stdout.writeln('✅ TKA Remote Dart Backend siap di http://localhost:8787');
        break;
      }
    }
  }

  final flutterCmd = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final flutterArgs =
      args.isNotEmpty
          ? args
          : <String>['run', '-d', 'chrome', '--web-port=5500'];

  stdout.writeln('🌐 Menjalankan: $flutterCmd ${flutterArgs.join(' ')}');
  final flutterProc = await Process.start(
    flutterCmd,
    flutterArgs,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );

  final code = await flutterProc.exitCode;
  backendProc?.kill();
  exit(code);
}

Future<bool> _isBackendHealthy() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 1);
  try {
    final req = await client.getUrl(Uri.parse('http://localhost:8787/health'));
    final res = await req.close();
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
