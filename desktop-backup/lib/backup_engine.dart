import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:core/manifest.dart';
import 'package:crypto/crypto.dart';
import 'package:desktop_backup/scanner.dart';
import 'package:desktop_backup/source_fs.dart';

/// How files are laid out inside the chosen destination directory.
enum BackupLayout {
  preserveFolders('preserve', 'Keep original phone folders'),
  byCategory('category', 'Group into Images / Videos / Documents');

  final String id;
  final String label;
  const BackupLayout(this.id, this.label);

  static BackupLayout fromId(String? id) {
    for (final l in values) {
      if (l.id == id) return l;
    }
    return BackupLayout.preserveFolders;
  }
}

class BackupProgress {
  final int currentFile;
  final int totalFiles;
  final int bytesCopied;
  final int totalBytes;
  final String currentPath;
  final String phase; // copying | verifying | manifest

  const BackupProgress({
    required this.currentFile,
    required this.totalFiles,
    required this.bytesCopied,
    required this.totalBytes,
    required this.currentPath,
    required this.phase,
  });

  Map<String, dynamic> toJson() => {
    'currentFile': currentFile,
    'totalFiles': totalFiles,
    'bytesCopied': bytesCopied,
    'totalBytes': totalBytes,
    'currentPath': currentPath,
    'phase': phase,
  };
}

class BackupResult {
  final String destination;
  final int totalSelected;
  final int copied;
  final int skippedAlreadyBackedUp;
  final List<String> conflicts;
  final List<String> failed;
  final int totalBytesCopied;
  final int elapsedMs;
  final bool verified;
  final bool cancelled;
  final bool manifestWritten;
  final String? manifestError;
  final String? fatalError;

  const BackupResult({
    required this.destination,
    this.totalSelected = 0,
    this.copied = 0,
    this.skippedAlreadyBackedUp = 0,
    this.conflicts = const [],
    this.failed = const [],
    this.totalBytesCopied = 0,
    this.elapsedMs = 0,
    this.verified = false,
    this.cancelled = false,
    this.manifestWritten = false,
    this.manifestError,
    this.fatalError,
  });

  bool get isOk =>
      fatalError == null &&
      !cancelled &&
      failed.isEmpty &&
      conflicts.isEmpty &&
      manifestError == null &&
      (copied + skippedAlreadyBackedUp == totalSelected);

  Map<String, dynamic> toJson() => {
    'destination': destination,
    'totalSelected': totalSelected,
    'copied': copied,
    'skippedAlreadyBackedUp': skippedAlreadyBackedUp,
    'conflicts': conflicts,
    'failed': failed,
    'totalBytesCopied': totalBytesCopied,
    'elapsedMs': elapsedMs,
    'verified': verified,
    'cancelled': cancelled,
    'manifestWritten': manifestWritten,
    'manifestError': manifestError,
    'fatalError': fatalError,
    'isOk': isOk,
  };
}

/// Returns available bytes at [dirPath] on Linux/macOS/Windows, or null if
/// unavailable.
Future<int?> getAvailableBytes(String dirPath) async {
  try {
    if (Platform.isWindows) {
      final rootMatch = RegExp(r'^([A-Za-z]):').firstMatch(dirPath);
      if (rootMatch == null) return null;
      final drive = rootMatch.group(1)!.toUpperCase();
      final result = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        "(Get-PSDrive -Name '$drive').Free",
      ]);
      if (result.exitCode != 0) return null;
      return int.tryParse((result.stdout as String).trim());
    }
    final result = await Process.run('df', ['-PB1', dirPath]);
    if (result.exitCode != 0) return null;
    final lines = (result.stdout as String).trim().split('\n');
    if (lines.length < 2) return null;
    final fields = lines.last.trim().split(RegExp(r'\s+'));
    if (fields.length < 4) return null;
    return int.tryParse(fields[3]);
  } on ProcessException {
    return null;
  }
}

/// Copies selected files from source (STRICTLY read-only) into [destination],
/// hashing each source file while copying, fsyncing, optionally re-reading to
/// verify SHA-256, and writing a `core` v1 `manifest.json` safely.
Future<BackupResult> runBackup({
  required List<ScannedFile> files,
  required String destination,
  BackupLayout layout = BackupLayout.preserveFolders,
  bool verifyAfterCopy = true,
  bool Function()? isCancelled,
  void Function(BackupProgress progress)? onProgress,
  Future<int?> Function(String path)? freeSpaceChecker,
  SourceBackend? sourceBackend,
}) async {
  final activeSource = sourceBackend ?? createDefaultSourceBackend();
  if (files.isEmpty) {
    return BackupResult(
      destination: destination,
      fatalError: 'No files selected for backup.',
    );
  }

  final destDir = Directory(destination);
  try {
    if (!await destDir.exists()) {
      await destDir.create(recursive: true);
    }
  } on FileSystemException catch (e) {
    return BackupResult(
      destination: destination,
      totalSelected: files.length,
      fatalError: 'Cannot create destination folder: ${e.message}',
    );
  }

  final totalBytes = files.fold<int>(0, (sum, f) => sum + f.size);
  onProgress?.call(
    BackupProgress(
      currentFile: 0,
      totalFiles: files.length,
      bytesCopied: 0,
      totalBytes: totalBytes,
      currentPath: 'Checking destination free space…',
      phase: 'preparing',
    ),
  );
  final checkFree = freeSpaceChecker ?? getAvailableBytes;
  final available = await checkFree(destDir.path);
  if (available != null && available < totalBytes) {
    return BackupResult(
      destination: destination,
      totalSelected: files.length,
      fatalError:
          'Not enough free space in destination. Need ${_fmtBytes(totalBytes)}, available ${_fmtBytes(available)}.',
    );
  }

  final destRoot = destDir.path.endsWith('/') && destDir.path.length > 1
      ? destDir.path.substring(0, destDir.path.length - 1)
      : destDir.path;

  // Load existing manifest.json if present so incremental runs keep prior entries.
  final manifestFile = File('$destRoot/manifest.json');
  final mergedEntries = <String, ManifestEntry>{};
  String? manifestError;
  var canWriteManifest = true;

  if (await manifestFile.exists()) {
    try {
      final raw = await manifestFile.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('manifest.json root is not an object');
      }
      final existing = Manifest.fromJson(decoded);
      for (final entry in existing.entries) {
        mergedEntries[entry.path] = entry;
      }
    } catch (e) {
      canWriteManifest = false;
      manifestError =
          'Existing manifest.json could not be parsed ($e); left untouched to avoid data loss.';
    }
  }

  final stopwatch = Stopwatch()..start();
  var copied = 0;
  var skipped = 0;
  var bytesCopiedTotal = 0;
  final conflicts = <String>[];
  final failed = <String>[];
  var cancelled = false;

  for (var i = 0; i < files.length; i++) {
    if (isCancelled?.call() == true) {
      cancelled = true;
      break;
    }

    final file = files[i];
    final targetRel = _targetRelativePath(file, layout);
    if (!_isSafeRelativePath(targetRel)) {
      failed.add('${file.relativePath} (unsafe relative path)');
      continue;
    }

    final targetPath = '$destRoot/$targetRel';
    final targetFile = File(targetPath);

    onProgress?.call(
      BackupProgress(
        currentFile: i + 1,
        totalFiles: files.length,
        bytesCopied: bytesCopiedTotal,
        totalBytes: totalBytes,
        currentPath: file.relativePath,
        phase: 'copying',
      ),
    );

    // Check if destination already exists: skip if identical, conflict if different.
    if (await targetFile.exists()) {
      onProgress?.call(
        BackupProgress(
          currentFile: i + 1,
          totalFiles: files.length,
          bytesCopied: bytesCopiedTotal,
          totalBytes: totalBytes,
          currentPath: file.relativePath,
          phase: 'checking',
        ),
      );
      try {
        final existingStat = await targetFile.stat();
        final existingHash = await _hashStream(targetFile.openRead());
        final sourceHash = await _hashStream(activeSource.openRead(file.fullPath));
        if (existingStat.size == file.size && existingHash == sourceHash) {
          skipped++;
          bytesCopiedTotal += file.size;
          mergedEntries[targetRel] = ManifestEntry(
            path: targetRel,
            size: file.size,
            modifiedMs: file.modifiedMs,
            sha256: existingHash,
          );
          onProgress?.call(
            BackupProgress(
              currentFile: i + 1,
              totalFiles: files.length,
              bytesCopied: bytesCopiedTotal,
              totalBytes: totalBytes,
              currentPath: file.relativePath,
              phase: 'checking',
            ),
          );
          continue;
        } else {
          conflicts.add('$targetRel (existing file differs — not overwritten)');
          continue;
        }
      } on FileSystemException catch (e) {
        failed.add('${file.relativePath} (${e.message})');
        continue;
      }
    }

    final tempFile = File('$targetPath.phonebackup.tmp');
    try {
      await targetFile.parent.create(recursive: true);

      final copyHash = await _copyAndHash(
        sourceStream: activeSource.openRead(file.fullPath),
        tempTarget: tempFile,
        onBytes: (copiedForFile) {
          onProgress?.call(
            BackupProgress(
              currentFile: i + 1,
              totalFiles: files.length,
              bytesCopied: bytesCopiedTotal + copiedForFile,
              totalBytes: totalBytes,
              currentPath: file.relativePath,
              phase: 'copying',
            ),
          );
        },
        isCancelled: isCancelled,
      );

      if (copyHash == null) {
        await _safeDelete(tempFile);
        cancelled = true;
        break;
      }

      if (copyHash.bytes != file.size) {
        await _safeDelete(tempFile);
        failed.add(
          '${file.relativePath} (size changed during copy: expected ${file.size}, got ${copyHash.bytes})',
        );
        continue;
      }

      if (verifyAfterCopy) {
        onProgress?.call(
          BackupProgress(
            currentFile: i + 1,
            totalFiles: files.length,
            bytesCopied: bytesCopiedTotal + copyHash.bytes,
            totalBytes: totalBytes,
            currentPath: file.relativePath,
            phase: 'verifying',
          ),
        );
        final verifyHash = await _hashStream(tempFile.openRead());
        if (verifyHash != copyHash.sha256) {
          await _safeDelete(tempFile);
          failed.add(
            '${file.relativePath} (verification hash mismatch)',
          );
          continue;
        }
      }

      await tempFile.rename(targetPath);

      try {
        await targetFile.setLastModified(
          DateTime.fromMillisecondsSinceEpoch(file.modifiedMs),
        );
      } on FileSystemException {
        // Non-fatal on filesystems that restrict timestamp updates.
      }

      copied++;
      bytesCopiedTotal += copyHash.bytes;
      mergedEntries[targetRel] = ManifestEntry(
        path: targetRel,
        size: copyHash.bytes,
        modifiedMs: file.modifiedMs,
        sha256: copyHash.sha256,
      );
      onProgress?.call(
        BackupProgress(
          currentFile: i + 1,
          totalFiles: files.length,
          bytesCopied: bytesCopiedTotal,
          totalBytes: totalBytes,
          currentPath: file.relativePath,
          phase: 'copying',
        ),
      );
    } on FileSystemException catch (e) {
      await _safeDelete(tempFile);
      failed.add('${file.relativePath} (${e.message})');
    } catch (e) {
      await _safeDelete(tempFile);
      failed.add('${file.relativePath} ($e)');
    }
  }

  var manifestWritten = false;
  if (canWriteManifest && mergedEntries.isNotEmpty) {
    onProgress?.call(
      BackupProgress(
        currentFile: files.length,
        totalFiles: files.length,
        bytesCopied: bytesCopiedTotal,
        totalBytes: totalBytes,
        currentPath: 'manifest.json',
        phase: 'manifest',
      ),
    );
    try {
      final sortedEntries = mergedEntries.values.toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      final manifest = Manifest(sortedEntries);
      final encoded = const JsonEncoder.withIndent('  ').convert(manifest.toJson());
      final tmpManifest = File('$destRoot/manifest.json.phonebackup.tmp');
      final raf = await tmpManifest.open(mode: FileMode.write);
      try {
        await raf.writeString('$encoded\n');
        await raf.flush();
      } finally {
        await raf.close();
      }
      await tmpManifest.rename(manifestFile.path);
      manifestWritten = true;
    } catch (e) {
      manifestError = 'Failed to write manifest.json: $e';
    }
  }

  stopwatch.stop();
  return BackupResult(
    destination: destRoot,
    totalSelected: files.length,
    copied: copied,
    skippedAlreadyBackedUp: skipped,
    conflicts: conflicts,
    failed: failed,
    totalBytesCopied: bytesCopiedTotal,
    elapsedMs: stopwatch.elapsedMilliseconds,
    verified: verifyAfterCopy,
    cancelled: cancelled,
    manifestWritten: manifestWritten,
    manifestError: manifestError,
  );
}

String _targetRelativePath(ScannedFile file, BackupLayout layout) {
  switch (layout) {
    case BackupLayout.preserveFolders:
      return file.relativePath;
    case BackupLayout.byCategory:
      return '${file.category.label}/${file.relativePath}';
  }
}

bool _isSafeRelativePath(String raw) {
  if (raw.isEmpty || raw.startsWith('/') || raw.contains('\\')) return false;
  for (final part in raw.split('/')) {
    if (part.isEmpty || part == '.' || part == '..') return false;
  }
  return true;
}

class _CopyHashOutcome {
  final int bytes;
  final String sha256;
  const _CopyHashOutcome(this.bytes, this.sha256);
}

Future<_CopyHashOutcome?> _copyAndHash({
  required Stream<List<int>> sourceStream,
  required File tempTarget,
  required void Function(int bytes) onBytes,
  bool Function()? isCancelled,
}) async {
  late Digest digest;
  final sink = sha256.startChunkedConversion(
    ChunkedConversionSink<Digest>.withCallback((chunks) {
      digest = chunks.single;
    }),
  );

  final raf = await tempTarget.open(mode: FileMode.write);
  var written = 0;
  var lastReport = 0;
  try {
    await for (final chunk in sourceStream) {
      if (isCancelled?.call() == true) {
        sink.close();
        return null;
      }
      sink.add(chunk);
      await raf.writeFrom(chunk);
      written += chunk.length;
      if (written - lastReport >= 256 * 1024) {
        lastReport = written;
        onBytes(written);
      }
    }
    await raf.flush();
    sink.close();
    return _CopyHashOutcome(written, digest.toString());
  } finally {
    await raf.close();
  }
}

Future<String> _hashStream(Stream<List<int>> stream) async {
  final digest = await sha256.bind(stream).first;
  return digest.toString();
}

Future<void> _safeDelete(File file) async {
  try {
    if (await file.exists()) {
      await file.delete();
    }
  } on FileSystemException {
    // Ignore cleanup errors.
  }
}

String _fmtBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}
