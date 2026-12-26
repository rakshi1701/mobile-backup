import 'dart:io';

import 'package:desktop_backup/server.dart';

const _usage = '''
Usage:
  desktop-backup [ui] [--open] [--port <port>]
''';

Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.contains('-h')) {
    stdout.write(_usage);
    exit(0);
  }

  final normalized = args.isNotEmpty && args.first == 'ui' ? args.sublist(1) : args;
  final open = normalized.contains('--open');
  final portRaw = _readFlag(normalized, '--port');
  var port = 0;
  if (portRaw != null) {
    final parsed = int.tryParse(portRaw);
    if (parsed == null || parsed < 0 || parsed > 65535) {
      stderr.writeln('Invalid --port value: $portRaw');
      exit(64);
    }
    port = parsed;
  }

  final stateFile = _stateFile();
  if (port == 0 && open) {
    final existing = await _readAliveLaunchUri(stateFile);
    if (existing != null) {
      stdout.writeln('Reopening existing Phone Backup (USB) at: $existing');
      await stdout.flush();
      await openInBrowser(existing);
      return;
    }
  }

  final server = DesktopBackupServer();
  await server.start(port: port);
  final uri = server.launchUri;
  await _writeStateFile(stateFile, uri);

  stdout.writeln('Phone Backup (USB) running at: $uri');
  await stdout.flush();

  if (open) {
    await openInBrowser(uri);
  }

  try {
    await server.done;
  } finally {
    await _removeStateFileIfMatches(stateFile, uri);
  }
}

File _stateFile() {
  final runtimeDir = Platform.environment['XDG_RUNTIME_DIR'];
  final dir = (runtimeDir != null && runtimeDir.isNotEmpty)
      ? runtimeDir
      : Directory.systemTemp.path;
  return File('$dir/phonebackup-usb.url');
}

Future<Uri?> _readAliveLaunchUri(File file) async {
  if (!await file.exists()) return null;
  try {
    final raw = (await file.readAsString()).trim();
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.host != '127.0.0.1' || uri.port <= 0) return null;
    final token = uri.queryParameters['token'];
    if (token == null || token.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(milliseconds: 500);
    try {
      final req = await client.getUrl(uri.replace(path: '/api/state', queryParameters: {}));
      req.headers.set('X-Session-Token', token);
      final res = await req.close().timeout(const Duration(milliseconds: 500));
      await res.drain<void>();
      return res.statusCode == HttpStatus.ok ? uri : null;
    } finally {
      client.close(force: true);
    }
  } catch (_) {
    return null;
  }
}

Future<void> _writeStateFile(File file, Uri uri) async {
  try {
    await file.writeAsString('${uri.toString()}\n', flush: true);
    if (Platform.isLinux || Platform.isMacOS) {
      await Process.run('chmod', ['600', file.path]);
    }
  } catch (_) {
    // Non-fatal; app still works without single-instance reuse.
  }
}

Future<void> _removeStateFileIfMatches(File file, Uri uri) async {
  try {
    if (await file.exists() && (await file.readAsString()).trim() == uri.toString()) {
      await file.delete();
    }
  } catch (_) {
    // Ignore cleanup errors.
  }
}

String? _readFlag(List<String> args, String name) {
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == name && i + 1 < args.length) return args[i + 1];
    if (arg.startsWith('$name=')) return arg.substring(name.length + 1);
  }
  return null;
}
