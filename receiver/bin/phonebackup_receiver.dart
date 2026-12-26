import 'dart:io';

import 'package:receiver/verify.dart';
import 'package:receiver/web_ui.dart';

const _usage = '''
Usage:
  phonebackup-receiver ui [--dir <folder>] [--open] [--port <port>]
  phonebackup-receiver verify --dir <folder>
  phonebackup-receiver serve --dir <folder>   (planned for Sprint 4)
''';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.first == '--help' || args.first == '-h') {
    stdout.write(_usage);
    exit(args.isEmpty ? 64 : 0);
  }

  final command = args.first;
  final rest = args.sublist(1);

  switch (command) {
    case 'ui':
      exit(await _runUi(rest));
    case 'verify':
      final dir = _readFlag(rest, '--dir');
      if (dir == null || dir.isEmpty) {
        stderr.writeln('Missing required option: --dir <folder>');
        stderr.write(_usage);
        exit(64);
      }
      exit(await _runVerify(dir));
    case 'serve':
      stderr.writeln(
        'Wi-Fi receiver (serve) is not implemented yet — planned for Sprint 4.',
      );
      exit(2);
    default:
      stderr.writeln('Unknown command: $command');
      stderr.write(_usage);
      exit(64);
  }
}

String? _readFlag(List<String> args, String name) {
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == name && i + 1 < args.length) {
      return args[i + 1];
    }
    if (arg.startsWith('$name=')) {
      return arg.substring(name.length + 1);
    }
  }
  return null;
}

Future<int> _runUi(List<String> args) async {
  final dir = _readFlag(args, '--dir');
  final open = args.contains('--open');
  final portRaw = _readFlag(args, '--port');
  var port = 0;
  if (portRaw != null) {
    final parsed = int.tryParse(portRaw);
    if (parsed == null || parsed < 0 || parsed > 65535) {
      stderr.writeln('Invalid --port value: $portRaw');
      return 64;
    }
    port = parsed;
  }

  final server = WebUiServer(
    initialDir: (dir != null && dir.isNotEmpty) ? dir : null,
    autoStart: dir != null && dir.isNotEmpty,
  );
  await server.start(port: port);
  final uri = server.launchUri;
  stdout.writeln('Phone Backup Web UI running at: $uri');
  stdout.flush();

  if (open) {
    await openInBrowser(uri);
  }

  await server.done;
  return 0;
}

Future<int> _runVerify(String dir) async {
  stdout.writeln('Verifying backup folder: $dir');
  final result = await verifyBackupDir(
    dir,
    onProgress: (current, total, path) {
      stdout.writeln('[$current/$total] Checking $path');
    },
  );

  if (result.fatalError != null) {
    stderr.writeln('\nFAILED: ${result.fatalError}');
    return 1;
  }

  stdout.writeln();
  stdout.writeln('Verified: ${result.verifiedEntries} / ${result.totalEntries}');

  _printSection('Missing files', result.missing);
  _printSection('Size mismatches', result.sizeMismatches);
  _printSection('Hash mismatches', result.hashMismatches);
  _printSection('Invalid manifest entries', result.badEntries);
  _printSection('Unreadable files', result.unreadable);
  _printSection('Extra files (not in manifest)', result.extraFiles);

  if (result.isOk) {
    stdout.writeln('\nRESULT: PASS — every file in manifest.json matched.');
    return 0;
  }

  stdout.writeln('\nRESULT: FAIL — backup verification did not pass.');
  return 1;
}

void _printSection(String title, List<String> items) {
  if (items.isEmpty) return;
  stdout.writeln('$title (${items.length}):');
  for (final item in items) {
    stdout.writeln('  - $item');
  }
}
