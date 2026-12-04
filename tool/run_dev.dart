import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// ============================================================================
/// TKA DEV LAUNCHER (REMOTE DART BACKEND :8787 + FLUTTER :5500)
/// ============================================================================
/// Menjamin `remote_backend` ter-install dependensinya (`dart pub get`),
/// menyalakan `remote_backend/bin/server.dart`, menunggu hingga `/health`
/// benar-benar merespons `200 OK`, lalu menjalankan aplikasi Flutter client.
///
/// Dengan mekanisme ini, setelah `git pull` di laptop mana pun:
/// - Dependensi `tka_remote_backend` otomatis ter-resolve tanpa error manual.
/// - Flutter tidak akan keburu terbuka sebelum backend `:8787` siap,
///   sehingga seluruh request tetap melalui `http://localhost:8787` dan
///   tidak langsung jatuh ke URL Supabase Cloud.
Future<void> main(List<String> args) async {
  final allowFailover = args.contains('--allow-failover');
  final forwardedArgs = args.where((a) => a != '--allow-failover').toList();

  stdout.writeln(
    '================================================================',
  );
  stdout.writeln(
    '🚀 TKA DEV LAUNCHER — Menyiapkan Remote Dart Backend (:8787)...',
  );
  stdout.writeln(
    '================================================================',
  );

  final backendDir = Directory('remote_backend');
  if (!backendDir.existsSync()) {
    stderr.writeln(
      '❌ Folder "remote_backend/" tidak ditemukan. Jalankan perintah ini dari root folder project appstka.',
    );
    exit(1);
  }

  Process? backendProc;
  final alreadyUp = await _isBackendHealthy();
  if (alreadyUp) {
    stdout.writeln(
      '✅ TKA Remote Dart Backend sudah aktif di http://localhost:8787',
    );
  } else {
    final depsOk = await _ensureRemoteBackendDependencies(backendDir);
    if (!depsOk) {
      stderr.writeln(
        '❌ Gagal menjalankan "dart pub get" di folder remote_backend/. '
        'Periksa koneksi internet Anda lalu coba jalankan: cd remote_backend && dart pub get',
      );
      if (!allowFailover) exit(1);
    }

    var started = await _startAndWaitForBackend(
      backendDir,
      onProcessStarted: (p) => backendProc = p,
    );

    // Retry 1x dengan paksa `dart pub get` jika percobaan pertama gagal
    if (!started.healthy && started.packageError) {
      stdout.writeln(
        '🔄 Mendeteksi package remote_backend belum ter-resolve. Menjalankan ulang "dart pub get"...',
      );
      final retryDepsOk = await _ensureRemoteBackendDependencies(
        backendDir,
        force: true,
      );
      if (retryDepsOk) {
        started = await _startAndWaitForBackend(
          backendDir,
          onProcessStarted: (p) => backendProc = p,
        );
      }
    }

    if (!started.healthy) {
      backendProc?.kill();
      stderr.writeln(
        '\n❌ TKA Remote Dart Backend (:8787) gagal menyala sehingga Flutter tidak dijalankan '
        '(untuk mencegah permintaan keluar langsung ke URL Supabase Cloud).',
      );
      stderr.writeln(
        '   Cek log error [RemoteBackend] di atas, atau jalankan manual:\n'
        '   cd remote_backend && dart pub get && dart run bin/server.dart',
      );
      stderr.writeln(
        '   (Tambahkan flag --allow-failover jika Anda memang ingin menjalankan Flutter tanpa backend lokal.)',
      );
      if (!allowFailover) exit(1);
    }
  }

  final flutterCmd = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final flutterArgs =
      forwardedArgs.isNotEmpty
          ? forwardedArgs
          : <String>['run', '-d', 'chrome', '--web-port=5500'];

  stdout.writeln('🌐 Menjalankan: $flutterCmd ${flutterArgs.join(' ')}');
  final flutterProc = await Process.start(
    flutterCmd,
    flutterArgs,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );

  // Pastikan backend ikut berhenti dengan rapi saat developer menekan Ctrl+C
  StreamSubscription<ProcessSignal>? sigIntSub;
  try {
    sigIntSub = ProcessSignal.sigint.watch().listen((_) {
      backendProc?.kill();
    });
  } catch (_) {}

  final code = await flutterProc.exitCode;
  await sigIntSub?.cancel();
  backendProc?.kill();
  exit(code);
}

/// Memeriksa apakah `remote_backend/.dart_tool/package_config.json` sudah ada,
/// memuat package `tka_remote_backend`, dan tidak lebih lama dari `pubspec.yaml`.
bool _needsPubGet(Directory backendDir) {
  final pubspecFile = File('${backendDir.path}/pubspec.yaml');
  final pkgConfigFile = File(
    '${backendDir.path}/.dart_tool/package_config.json',
  );
  if (!pkgConfigFile.existsSync()) return true;

  try {
    final content = pkgConfigFile.readAsStringSync();
    if (!content.contains('"tka_remote_backend"') &&
        !content.contains('tka_remote_backend')) {
      return true;
    }
    if (pubspecFile.existsSync()) {
      final pubspecMod = pubspecFile.lastModifiedSync();
      final pkgMod = pkgConfigFile.lastModifiedSync();
      if (pubspecMod.isAfter(pkgMod)) {
        return true;
      }
    }
  } catch (_) {
    return true;
  }
  return false;
}

Future<bool> _ensureRemoteBackendDependencies(
  Directory backendDir, {
  bool force = false,
}) async {
  if (!force && !_needsPubGet(backendDir)) {
    return true;
  }

  stdout.writeln(
    '📦 Menyiapkan dependensi remote_backend (dart pub get)...',
  );
  final pubProc = await Process.start(
    Platform.resolvedExecutable,
    ['pub', 'get'],
    workingDirectory: backendDir.path,
    mode: ProcessStartMode.inheritStdio,
  );
  final exitCode = await pubProc.exitCode;
  if (exitCode == 0 && !_needsPubGet(backendDir)) {
    stdout.writeln('✅ Dependensi remote_backend siap.');
    return true;
  }
  return false;
}

Future<({bool healthy, bool packageError})> _startAndWaitForBackend(
  Directory backendDir, {
  required void Function(Process proc) onProcessStarted,
}) async {
  stdout.writeln(
    '🛡️  Menyalakan TKA Remote Dart Backend (remote_backend/bin/server.dart)...',
  );

  final proc = await Process.start(
    Platform.resolvedExecutable,
    ['run', 'bin/server.dart'],
    workingDirectory: backendDir.path,
    mode: ProcessStartMode.normal,
  );
  onProcessStarted(proc);

  var exitedEarly = false;
  var sawPackageError = false;

  proc.stdout.transform(utf8.decoder).listen((data) {
    stdout.write('[RemoteBackend] $data');
  });
  proc.stderr.transform(utf8.decoder).listen((data) {
    if (data.contains("Couldn't resolve the package") ||
        data.contains('package:tka_remote_backend')) {
      sawPackageError = true;
    }
    stderr.write('[RemoteBackend] $data');
  });

  unawaited(
    proc.exitCode.then((_) {
      exitedEarly = true;
    }),
  );

  // Tunggu maksimal 45 detik (90 x 500ms) untuk mengakomodasi cold compile Dart pertama kali
  for (var i = 0; i < 90; i++) {
    if (exitedEarly) {
      return (healthy: false, packageError: sawPackageError);
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (await _isBackendHealthy()) {
      stdout.writeln(
        '✅ TKA Remote Dart Backend siap di http://localhost:8787',
      );
      return (healthy: true, packageError: false);
    }
  }

  return (healthy: false, packageError: sawPackageError);
}

Future<bool> _isBackendHealthy() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 1);
  try {
    final req = await client
        .getUrl(Uri.parse('http://localhost:8787/health'))
        .timeout(const Duration(seconds: 1));
    final res = await req.close().timeout(const Duration(seconds: 1));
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
