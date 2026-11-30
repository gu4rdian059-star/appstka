import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// ============================================================================
/// TKA ONE-COMMAND DEV LAUNCHER (AUTO-START GATEWAY :8787 + FLUTTER WEB :5500)
/// ============================================================================
/// Menjamin siapa pun di dalam tim (Backend maupun Frontend setelah `git pull`)
/// otomatis menyalakan TKA Secure API Gateway (`http://localhost:8787`) terlebih dahulu
/// sebelum membuka Flutter Web (`http://localhost:5500`), sehingga URL asli Supabase
/// (`https://*.supabase.co`) TIDAK PERNAH terekspos ke publik di tab Network browser!
///
/// Cara pakai:
///   dart run tool/run_dev.dart
Future<void> main(List<String> args) async {
  stdout.writeln('================================================================');
  stdout.writeln('🚀 TKA DEV LAUNCHER — Menyiapkan Secure API Gateway (:8787)...');
  stdout.writeln('================================================================');

  Process? gatewayProc;
  final alreadyUp = await _isGatewayHealthy();
  if (alreadyUp) {
    stdout.writeln('✅ TKA Secure API Gateway sudah aktif di http://localhost:8787');
  } else {
    stdout.writeln('🛡️  Menyalakan TKA Secure API Gateway di background (port 8787)...');
    gatewayProc = await Process.start(
      Platform.resolvedExecutable,
      ['run', 'tool/secure_api_gateway.dart'],
      mode: ProcessStartMode.normal,
    );
    gatewayProc.stdout.transform(utf8.decoder).listen((data) {
      stdout.write('[Gateway] $data');
    });
    gatewayProc.stderr.transform(utf8.decoder).listen((data) {
      stderr.write('[Gateway] $data');
    });

    // Tunggu hingga Gateway siap melayani /health
    for (int i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (await _isGatewayHealthy()) {
        stdout.writeln('✅ Gateway siap di http://localhost:8787 (URL Supabase 100% tersembunyi).');
        break;
      }
    }
  }

  final flutterCmd = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final flutterArgs = args.isNotEmpty
      ? args
      : <String>['run', '-d', 'chrome', '--web-port=5500'];

  stdout.writeln('🌐 Menjalankan: $flutterCmd ${flutterArgs.join(' ')}');
  final flutterProc = await Process.start(
    flutterCmd,
    flutterArgs,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );

  final exitCode = await flutterProc.exitCode;
  gatewayProc?.kill();
  exit(exitCode);
}

Future<bool> _isGatewayHealthy() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 1);
  try {
    final req = await client.getUrl(Uri.parse('http://localhost:8787/health'));
    final res = await req.close();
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

