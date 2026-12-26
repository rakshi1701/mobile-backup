import 'dart:io';

import 'package:desktop_backup/categories.dart';

/// Detected Android device (or mounted storage source).
class DetectedDevice {
  final String id;
  final String name;
  final String rootPath;
  final List<String> storageRoots;
  final bool isMtp;

  const DetectedDevice({
    required this.id,
    required this.name,
    required this.rootPath,
    required this.storageRoots,
    required this.isMtp,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'rootPath': rootPath,
    'storageRoots': storageRoots,
    'isMtp': isMtp,
  };
}

/// One scanned source file (metadata only — hashing happens during copy).
class ScannedFile {
  final String fullPath;
  final String relativePath;
  final String folder;
  final String name;
  final int size;
  final int modifiedMs;
  final FileCategory category;

  const ScannedFile({
    required this.fullPath,
    required this.relativePath,
    required this.folder,
    required this.name,
    required this.size,
    required this.modifiedMs,
    required this.category,
  });

  Map<String, dynamic> toJson({required bool selected}) => {
    'relativePath': relativePath,
    'folder': folder,
    'name': name,
    'size': size,
    'modifiedMs': modifiedMs,
    'category': category.id,
    'selected': selected,
  };
}

class ScanSummary {
  final String sourcePath;
  final List<ScannedFile> files;
  final List<String> unreadable;
  final bool cancelled;

  const ScanSummary({
    required this.sourcePath,
    required this.files,
    required this.unreadable,
    this.cancelled = false,
  });
}

/// Strictly read-only scanner for GVFS MTP Android mounts and local folders.
/// Never writes, renames, or deletes any source file.
class DeviceScanner {
  final String? gvfsDirOverride;

  const DeviceScanner({this.gvfsDirOverride});

  Future<String?> _findGvfsDir() async {
    if (gvfsDirOverride != null) {
      return await Directory(gvfsDirOverride!).exists() ? gvfsDirOverride : null;
    }
    final xdgRuntime = Platform.environment['XDG_RUNTIME_DIR'];
    if (xdgRuntime != null && xdgRuntime.isNotEmpty) {
      final candidate = '$xdgRuntime/gvfs';
      if (await Directory(candidate).exists()) return candidate;
    }
    if (Platform.isLinux) {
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
    }
    return null;
  }

  /// Lists mounted Android MTP devices under `/run/user/<uid>/gvfs`.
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

  /// Walks [sourcePath] read-only and classifies every readable file.
  Future<ScanSummary> scan(
    String sourcePath, {
    bool includeHidden = false,
    bool skipAndroidSystemDirs = true,
    bool Function()? isCancelled,
    void Function(int count, int bytes, String currentFolder)? onProgress,
  }) async {
    final root = Directory(sourcePath);
    if (!await root.exists()) {
      return ScanSummary(
        sourcePath: sourcePath,
        files: const [],
        unreadable: ['Source folder does not exist: $sourcePath'],
      );
    }

    final normalizedRoot = sourcePath.endsWith('/') && sourcePath.length > 1
        ? sourcePath.substring(0, sourcePath.length - 1)
        : sourcePath;

    final files = <ScannedFile>[];
    final unreadable = <String>[];
    final pending = <String>[normalizedRoot];
    var totalBytes = 0;
    var cancelled = false;

    while (pending.isNotEmpty) {
      if (isCancelled?.call() == true) {
        cancelled = true;
        break;
      }

      final currentDir = pending.removeLast();
      final relDir = _relativeFrom(normalizedRoot, currentDir);
      onProgress?.call(files.length, totalBytes, relDir.isEmpty ? '/' : relDir);

      List<FileSystemEntity> children;
      try {
        children = await Directory(currentDir).list(followLinks: false).toList();
      } on FileSystemException catch (e) {
        unreadable.add('${relDir.isEmpty ? currentDir : relDir} (${e.message})');
        continue;
      }

      // Deterministic traversal order.
      children.sort((a, b) => a.path.compareTo(b.path));

      for (final child in children) {
        if (isCancelled?.call() == true) {
          cancelled = true;
          break;
        }

        final name = _basename(child.path);
        if (!includeHidden && name.startsWith('.')) {
          continue;
        }

        final relPath = _relativeFrom(normalizedRoot, child.path);
        if (skipAndroidSystemDirs && _isAndroidSystemDir(relPath)) {
          continue;
        }

        FileSystemEntityType type;
        try {
          type = await FileSystemEntity.type(child.path, followLinks: false);
        } on FileSystemException catch (e) {
          unreadable.add('$relPath (${e.message})');
          continue;
        }

        if (type == FileSystemEntityType.directory) {
          pending.add(child.path);
          continue;
        }
        if (type != FileSystemEntityType.file) {
          continue;
        }

        try {
          final stat = await child.stat();
          final folder = _dirname(relPath);
          final category = categorizePath(name);
          files.add(
            ScannedFile(
              fullPath: child.path,
              relativePath: relPath,
              folder: folder,
              name: name,
              size: stat.size,
              modifiedMs: stat.modified.millisecondsSinceEpoch,
              category: category,
            ),
          );
          totalBytes += stat.size;
          if (files.length % 25 == 0) {
            onProgress?.call(files.length, totalBytes, folder.isEmpty ? '/' : folder);
          }
        } on FileSystemException catch (e) {
          unreadable.add('$relPath (${e.message})');
        }
      }
      if (cancelled) break;
    }

    files.sort((a, b) => a.relativePath.compareTo(b.relativePath));
    onProgress?.call(files.length, totalBytes, cancelled ? 'Cancelled' : 'Done');
    return ScanSummary(
      sourcePath: normalizedRoot,
      files: files,
      unreadable: unreadable,
      cancelled: cancelled,
    );
  }

  static bool _isAndroidSystemDir(String relPath) {
    final segments = relPath.split('/');
    for (var i = 0; i + 1 < segments.length; i++) {
      if (segments[i] == 'Android' &&
          (segments[i + 1] == 'data' || segments[i + 1] == 'obb')) {
        return true;
      }
    }
    return false;
  }

  static String _friendlyMtpName(String mountName) {
    // Example: mtp:host=Android_Android_db2d971d -> Android (db2d971d)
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
    final clean = path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;
    final idx = clean.lastIndexOf('/');
    return idx >= 0 ? clean.substring(idx + 1) : clean;
  }

  static String _dirname(String relPath) {
    final idx = relPath.lastIndexOf('/');
    return idx >= 0 ? relPath.substring(0, idx) : '';
  }

  static String _relativeFrom(String root, String fullPath) {
    if (fullPath == root) return '';
    final prefix = root.endsWith('/') ? root : '$root/';
    if (fullPath.startsWith(prefix)) {
      return fullPath.substring(prefix.length);
    }
    return fullPath;
  }
}
