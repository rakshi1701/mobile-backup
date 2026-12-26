import 'package:desktop_backup/categories.dart';
import 'package:desktop_backup/source_fs.dart';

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

/// Strictly read-only scanner for Linux GVFS MTP mounts, Windows WPD devices,
/// and local folders. Never writes, renames, or deletes any source file.
class DeviceScanner {
  final String? gvfsDirOverride;
  final SourceBackend? _backendOverride;

  const DeviceScanner({this.gvfsDirOverride, SourceBackend? backend})
    : _backendOverride = backend;

  SourceBackend get backend =>
      _backendOverride ?? createDefaultSourceBackend(gvfsDirOverride: gvfsDirOverride);

  /// Lists mounted Android MTP devices.
  Future<List<DetectedDevice>> detectDevices() => backend.detectDevices();

  /// Walks [sourcePath] read-only and classifies every readable file.
  Future<ScanSummary> scan(
    String sourcePath, {
    bool includeHidden = false,
    bool skipAndroidSystemDirs = true,
    bool Function()? isCancelled,
    void Function(int count, int bytes, String currentFolder)? onProgress,
  }) async {
    final activeBackend = backend;
    final normalizedRoot = _trimTrailingSep(sourcePath);

    final files = <ScannedFile>[];
    final unreadable = <String>[];
    final pending = <({String path, String relDir})>[(path: normalizedRoot, relDir: '')];
    var totalBytes = 0;
    var cancelled = false;

    while (pending.isNotEmpty) {
      if (isCancelled?.call() == true) {
        cancelled = true;
        break;
      }

      final current = pending.removeLast();
      onProgress?.call(files.length, totalBytes, current.relDir.isEmpty ? '/' : current.relDir);

      List<SourceEntry> children;
      try {
        children = await activeBackend.listDir(current.path);
      } catch (e) {
        unreadable.add('${current.relDir.isEmpty ? current.path : current.relDir} ($e)');
        continue;
      }

      children.sort((a, b) => a.name.compareTo(b.name));

      for (final child in children) {
        if (isCancelled?.call() == true) {
          cancelled = true;
          break;
        }

        if (!includeHidden && child.name.startsWith('.')) {
          continue;
        }

        final relPath = current.relDir.isEmpty ? child.name : '${current.relDir}/${child.name}';
        if (skipAndroidSystemDirs && _isAndroidSystemDir(relPath)) {
          continue;
        }

        if (child.isDir) {
          pending.add((path: child.path, relDir: relPath));
          continue;
        }

        final folder = current.relDir;
        final category = categorizePath(child.name);
        files.add(
          ScannedFile(
            fullPath: child.path,
            relativePath: relPath,
            folder: folder,
            name: child.name,
            size: child.size,
            modifiedMs: child.modifiedMs,
            category: category,
          ),
        );
        totalBytes += child.size;
        if (files.length % 25 == 0) {
          onProgress?.call(files.length, totalBytes, folder.isEmpty ? '/' : folder);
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

  static String _trimTrailingSep(String path) {
    if (path.startsWith('mtp://')) return path;
    if (path.length > 1 && (path.endsWith('/') || path.endsWith('\\'))) {
      // Keep Windows drive root like `C:\`.
      if (path.length == 3 && path[1] == ':') return path;
      return path.substring(0, path.length - 1);
    }
    return path;
  }
}
