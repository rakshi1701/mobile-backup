import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:desktop_backup/scanner.dart';

/// One directory entry returned by a [SourceBackend] (strictly read-only).
class SourceEntry {
  final String name;
  final String path;
  final bool isDir;
  final int size;
  final int modifiedMs;

  const SourceEntry({
    required this.name,
    required this.path,
    required this.isDir,
    this.size = 0,
    this.modifiedMs = 0,
  });
}

/// Strictly read-only abstraction over phone/folder storage so the scanner,
/// media previewer, and backup engine work on both Linux GVFS MTP and Windows
/// Portable Devices (WPD).
abstract class SourceBackend {
  bool handlesPath(String path);
  Future<List<DetectedDevice>> detectDevices();
  Future<List<SourceEntry>> listDir(String path);
  Future<int> statSize(String path);
  Stream<List<int>> openRead(String path, [int? start, int? end]);
}

/// Local filesystem & Linux GVFS MTP backend (`file` paths / Windows drives).
class PosixSourceBackend implements SourceBackend {
  final String? gvfsDirOverride;

  const PosixSourceBackend({this.gvfsDirOverride});

  @override
  bool handlesPath(String path) => !path.startsWith('mtp://');

  Future<String?> _findGvfsDir() async {
    if (gvfsDirOverride != null) {
      return await Directory(gvfsDirOverride!).exists() ? gvfsDirOverride : null;
    }
    if (!Platform.isLinux) return null;
    final xdgRuntime = Platform.environment['XDG_RUNTIME_DIR'];
    if (xdgRuntime != null && xdgRuntime.isNotEmpty) {
      final candidate = '$xdgRuntime/gvfs';
      if (await Directory(candidate).exists()) return candidate;
    }
    try {
      final uidResult = await Process.run('id', ['-u']);
      if (uidResult.exitCode == 0) {
        final uid = (uidResult.stdout as String).trim();
        final candidate = '/run/user/$uid/gvfs';
        if (await Directory(candidate).exists()) return candidate;
      }
    } on ProcessException {
      // Ignore if `id` is unavailable.
    }
    return null;
  }

  @override
  Future<List<DetectedDevice>> detectDevices() async {
    final gvfsDir = await _findGvfsDir();
    if (gvfsDir == null) return const [];

    final devices = <DetectedDevice>[];
    try {
      await for (final entity in Directory(gvfsDir).list(followLinks: false)) {
        final name = _basename(entity.path);
        if (!name.startsWith('mtp:')) continue;

        final storageRoots = <String>[];
        try {
          await for (final child in Directory(entity.path).list(followLinks: false)) {
            final type = await FileSystemEntity.type(child.path, followLinks: false);
            if (type == FileSystemEntityType.directory) {
              storageRoots.add(_basename(child.path));
            }
          }
        } on FileSystemException {
          // Device may still be locked or awaiting "File Transfer" permission.
        }
        storageRoots.sort();

        devices.add(
          DetectedDevice(
            id: name,
            name: _friendlyMtpName(name),
            rootPath: entity.path,
            storageRoots: storageRoots,
            isMtp: true,
          ),
        );
      }
    } on FileSystemException {
      return const [];
    }
    devices.sort((a, b) => a.name.compareTo(b.name));
    return devices;
  }

  @override
  Future<List<SourceEntry>> listDir(String path) async {
    final children = await Directory(path).list(followLinks: false).toList();
    final entries = <SourceEntry>[];
    for (final child in children) {
      try {
        final type = await FileSystemEntity.type(child.path, followLinks: false);
        if (type == FileSystemEntityType.directory) {
          entries.add(SourceEntry(name: _basename(child.path), path: child.path, isDir: true));
        } else if (type == FileSystemEntityType.file) {
          final stat = await child.stat();
          entries.add(
            SourceEntry(
              name: _basename(child.path),
              path: child.path,
              isDir: false,
              size: stat.size,
              modifiedMs: stat.modified.millisecondsSinceEpoch,
            ),
          );
        }
      } on FileSystemException {
        // Skip only the single unreadable entry instead of hiding the rest of the folder.
      }
    }
    return entries;
  }

  @override
  Future<int> statSize(String path) async {
    return (await File(path).stat()).size;
  }

  @override
  Stream<List<int>> openRead(String path, [int? start, int? end]) {
    return File(path).openRead(start, end);
  }

  static String _friendlyMtpName(String mountName) {
    final prefix = 'mtp:host=';
    if (!mountName.startsWith(prefix)) return mountName;
    final raw = mountName.substring(prefix.length);
    final parts = raw.split('_').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'Android Device';
    final unique = <String>[];
    for (final p in parts) {
      if (unique.isEmpty || unique.last.toLowerCase() != p.toLowerCase()) {
        unique.add(p);
      }
    }
    if (unique.length >= 2) {
      final serial = unique.last;
      final label = unique.sublist(0, unique.length - 1).join(' ');
      return '$label ($serial)';
    }
    return unique.first;
  }

  static String _basename(String path) {
    final normalized = path.replaceAll('\\', '/');
    final clean = normalized.endsWith('/') && normalized.length > 1
        ? normalized.substring(0, normalized.length - 1)
        : normalized;
    final idx = clean.lastIndexOf('/');
    return idx >= 0 ? clean.substring(idx + 1) : clean;
  }
}

/// Runner abstraction so [WindowsMtpBackend] can be unit tested on any OS.
typedef MtpJsonRunner = Future<String> Function(List<String> args);
typedef MtpStreamRunner = Stream<List<int>> Function(List<String> args);

/// Read-only Windows Portable Devices (WPD) backend backed by `mtp_helper.exe`.
///
/// Path format: `mtp://<base64url-device-key>|<remote-device-path>`
class WindowsMtpBackend implements SourceBackend {
  final String helperPath;
  final MtpJsonRunner? _jsonRunner;
  final MtpStreamRunner? _streamRunner;

  const WindowsMtpBackend({
    required this.helperPath,
    MtpJsonRunner? jsonRunner,
    MtpStreamRunner? streamRunner,
  }) : _jsonRunner = jsonRunner,
       _streamRunner = streamRunner;

  /// Resolves `mtp_helper.exe` next to the compiled `desktop-backup.exe` binary.
  static String? defaultHelperPath() {
    if (!Platform.isWindows) return null;
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidate = '$exeDir${Platform.pathSeparator}mtp_helper.exe';
    if (File(candidate).existsSync()) return candidate;
    final devCandidate = '$exeDir${Platform.pathSeparator}..${Platform.pathSeparator}windows${Platform.pathSeparator}mtp_helper${Platform.pathSeparator}bin${Platform.pathSeparator}Release${Platform.pathSeparator}net8.0-windows${Platform.pathSeparator}win-x64${Platform.pathSeparator}publish${Platform.pathSeparator}mtp_helper.exe';
    if (File(devCandidate).existsSync()) return devCandidate;
    return null;
  }

  static bool isMtpUri(String path) => path.startsWith('mtp://');

  static ({String deviceKey, String remotePath})? parseUri(String uri) {
    if (!isMtpUri(uri)) return null;
    final rest = uri.substring('mtp://'.length);
    final sep = rest.indexOf('|');
    if (sep <= 0 || sep >= rest.length - 1) return null;
    return (
      deviceKey: rest.substring(0, sep),
      remotePath: rest.substring(sep + 1),
    );
  }

  @override
  bool handlesPath(String path) => isMtpUri(path);

  Future<String> _runJson(List<String> args) async {
    if (_jsonRunner != null) return _jsonRunner(args);
    final result = await Process.run(helperPath, args, stdoutEncoding: utf8, stderrEncoding: utf8);
    if (result.exitCode != 0) {
      throw FileSystemException(
        'MTP helper error: ${(result.stderr as String).trim()}',
        args.join(' '),
      );
    }
    return result.stdout as String;
  }

  Stream<List<int>> _runStream(List<String> args) {
    if (_streamRunner != null) return _streamRunner(args);
    final controller = StreamController<List<int>>();
    Process? process;
    controller.onListen = () async {
      try {
        process = await Process.start(helperPath, args);
        final stderrBuf = StringBuffer();
        process!.stderr.transform(utf8.decoder).listen(stderrBuf.write);
        await controller.addStream(process!.stdout);
        final code = await process!.exitCode;
        if (code != 0) {
          controller.addError(
            FileSystemException('MTP stream failed: ${stderrBuf.toString().trim()}'),
          );
        }
      } catch (e, st) {
        controller.addError(e, st);
      } finally {
        await controller.close();
      }
    };
    controller.onCancel = () {
      process?.kill();
    };
    return controller.stream;
  }

  @override
  Future<List<DetectedDevice>> detectDevices() async {
    if (_jsonRunner == null && !await File(helperPath).exists()) {
      return const [];
    }
    try {
      final raw = await _runJson(const ['devices']);
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final devices = <DetectedDevice>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        final id = item['id'] as String?;
        final name = item['name'] as String?;
        if (id == null || name == null) continue;
        final roots = <String>[];
        final rawRoots = item['storageRoots'];
        if (rawRoots is List) {
          for (final r in rawRoots) {
            if (r is String && r.isNotEmpty) roots.add(r);
          }
        }
        devices.add(
          DetectedDevice(
            id: id,
            name: name,
            rootPath: 'mtp://$id|\\',
            storageRoots: roots,
            isMtp: true,
          ),
        );
      }
      return devices;
    } on FileSystemException {
      return const [];
    } on FormatException {
      return const [];
    } on ProcessException {
      return const [];
    }
  }

  @override
  Future<List<SourceEntry>> listDir(String path) async {
    final parsed = parseUri(path);
    if (parsed == null) {
      throw FileSystemException('Invalid MTP path', path);
    }
    final raw = await _runJson([
      'list',
      '--device',
      parsed.deviceKey,
      '--path',
      parsed.remotePath,
    ]);
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw FileSystemException('Unexpected MTP list output', path);
    }
    final entries = <SourceEntry>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      final name = item['name'] as String?;
      final remote = item['path'] as String?;
      final isDir = item['isDir'] == true;
      if (name == null || remote == null) continue;
      entries.add(
        SourceEntry(
          name: name,
          path: 'mtp://${parsed.deviceKey}|$remote',
          isDir: isDir,
          size: (item['size'] as num?)?.toInt() ?? 0,
          modifiedMs: (item['modifiedMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return entries;
  }

  @override
  Future<int> statSize(String path) async {
    final parsed = parseUri(path);
    if (parsed == null) {
      throw FileSystemException('Invalid MTP path', path);
    }
    final raw = await _runJson([
      'stat',
      '--device',
      parsed.deviceKey,
      '--path',
      parsed.remotePath,
    ]);
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic> && decoded['size'] is num) {
      return (decoded['size'] as num).toInt();
    }
    throw FileSystemException('Invalid MTP stat output', path);
  }

  @override
  Stream<List<int>> openRead(String path, [int? start, int? end]) {
    final parsed = parseUri(path);
    if (parsed == null) {
      return Stream.error(FileSystemException('Invalid MTP path', path));
    }
    final args = <String>[
      'stream',
      '--device',
      parsed.deviceKey,
      '--path',
      parsed.remotePath,
      if (start != null) ...['--start', '$start'],
      if (end != null) ...['--end', '$end'],
    ];
    return _runStream(args);
  }
}

/// Picks the right read-only [SourceBackend] for a given path.
SourceBackend createDefaultSourceBackend({String? gvfsDirOverride}) {
  final posix = PosixSourceBackend(gvfsDirOverride: gvfsDirOverride);
  final helper = WindowsMtpBackend.defaultHelperPath();
  if (helper == null) return posix;
  return CompositeSourceBackend([
    WindowsMtpBackend(helperPath: helper),
    posix,
  ]);
}

/// Combines multiple [SourceBackend]s (e.g. Windows WPD + local drives).
class CompositeSourceBackend implements SourceBackend {
  final List<SourceBackend> backends;

  const CompositeSourceBackend(this.backends);

  SourceBackend _forPath(String path) {
    for (final b in backends) {
      if (b.handlesPath(path)) return b;
    }
    return backends.last;
  }

  @override
  bool handlesPath(String path) => backends.any((b) => b.handlesPath(path));

  @override
  Future<List<DetectedDevice>> detectDevices() async {
    final all = <DetectedDevice>[];
    for (final b in backends) {
      all.addAll(await b.detectDevices());
    }
    return all;
  }

  @override
  Future<List<SourceEntry>> listDir(String path) => _forPath(path).listDir(path);

  @override
  Future<int> statSize(String path) => _forPath(path).statSize(path);

  @override
  Stream<List<int>> openRead(String path, [int? start, int? end]) =>
      _forPath(path).openRead(path, start, end);
}
