import 'dart:convert';
import 'dart:io';

import 'package:core/manifest.dart';
import 'package:crypto/crypto.dart';

/// Read-only verification summary for a backup directory.
class VerifyResult {
  final int totalEntries;
  final int verifiedEntries;
  final List<String> missing;
  final List<String> sizeMismatches;
  final List<String> hashMismatches;
  final List<String> badEntries;
  final List<String> unreadable;
  final List<String> extraFiles;
  final String? fatalError;

  const VerifyResult({
    this.totalEntries = 0,
    this.verifiedEntries = 0,
    this.missing = const [],
    this.sizeMismatches = const [],
    this.hashMismatches = const [],
    this.badEntries = const [],
    this.unreadable = const [],
    this.extraFiles = const [],
    this.fatalError,
  });

  bool get isOk =>
      fatalError == null &&
      missing.isEmpty &&
      sizeMismatches.isEmpty &&
      hashMismatches.isEmpty &&
      badEntries.isEmpty &&
      unreadable.isEmpty &&
      verifiedEntries == totalEntries;
}

/// Normalizes and validates a relative manifest entry path.
/// Returns null if the path is empty, absolute, contains `..` or `.` segments,
/// or uses backslashes.
String? normalizeRelativePath(String raw) {
  if (raw.isEmpty || raw.startsWith('/') || raw.contains('\\')) {
    return null;
  }
  final parts = raw.split('/');
  for (final part in parts) {
    if (part.isEmpty || part == '.' || part == '..') {
      return null;
    }
  }
  return parts.join('/');
}

/// Verifies every file listed in `<dirPath>/manifest.json` against its
/// recorded size and SHA-256 hash. Strictly read-only.
Future<VerifyResult> verifyBackupDir(
  String dirPath, {
  void Function(int current, int total, String path)? onProgress,
}) async {
  final rootDir = Directory(dirPath);
  if (!await rootDir.exists()) {
    return VerifyResult(fatalError: 'Folder does not exist: $dirPath');
  }

  final rootResolved = await rootDir.resolveSymbolicLinks();
  final manifestFile = File('$rootResolved${Platform.pathSeparator}manifest.json');
  if (!await manifestFile.exists()) {
    return const VerifyResult(fatalError: 'manifest.json not found in folder');
  }

  final Manifest manifest;
  try {
    final raw = await manifestFile.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return const VerifyResult(fatalError: 'manifest.json root must be a JSON object');
    }
    manifest = Manifest.fromJson(decoded);
  } on FormatException catch (e) {
    return VerifyResult(fatalError: 'Invalid manifest.json: ${e.message}');
  } on FileSystemException catch (e) {
    return VerifyResult(fatalError: 'Cannot read manifest.json: ${e.message}');
  }

  final missing = <String>[];
  final sizeMismatches = <String>[];
  final hashMismatches = <String>[];
  final badEntries = <String>[];
  final unreadable = <String>[];
  final seenPaths = <String>{};
  var verified = 0;

  final total = manifest.entries.length;
  for (var i = 0; i < total; i++) {
    final entry = manifest.entries[i];
    final rel = normalizeRelativePath(entry.path);
    if (rel == null) {
      badEntries.add('${entry.path} (invalid path)');
      continue;
    }
    if (!seenPaths.add(rel)) {
      badEntries.add('$rel (duplicate manifest entry)');
      continue;
    }

    onProgress?.call(i + 1, total, rel);

    final candidatePath =
        '$rootResolved${Platform.pathSeparator}${rel.replaceAll('/', Platform.pathSeparator)}';
    final entityType = await FileSystemEntity.type(candidatePath, followLinks: false);
    if (entityType == FileSystemEntityType.notFound) {
      missing.add(rel);
      continue;
    }
    if (entityType != FileSystemEntityType.file) {
      badEntries.add('$rel (not a regular file)');
      continue;
    }

    final file = File(candidatePath);
    try {
      final resolved = await file.resolveSymbolicLinks();
      if (!_isWithinRoot(rootResolved, resolved)) {
        badEntries.add('$rel (escapes backup folder)');
        continue;
      }

      final stat = await file.stat();
      if (stat.size != entry.size) {
        sizeMismatches.add('$rel (expected ${entry.size} bytes, got ${stat.size})');
        continue;
      }

      final digest = await sha256.bind(file.openRead()).first;
      final actualHash = digest.toString();
      if (actualHash != entry.sha256) {
        hashMismatches.add('$rel (expected ${entry.sha256}, got $actualHash)');
        continue;
      }

      verified++;
    } on FileSystemException catch (e) {
      unreadable.add('$rel (${e.message})');
    }
  }

  final extraFiles = <String>[];
  try {
    await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
      final type = await FileSystemEntity.type(entity.path, followLinks: false);
      if (type != FileSystemEntityType.file) continue;
      final resolved = await entity.resolveSymbolicLinks();
      if (!_isWithinRoot(rootResolved, resolved)) continue;
      final rel = _relativeTo(rootResolved, resolved);
      if (rel == 'manifest.json') continue;
      if (!seenPaths.contains(rel)) {
        extraFiles.add(rel);
      }
    }
  } on FileSystemException catch (e) {
    unreadable.add('<listing> (${e.message})');
  }
  extraFiles.sort();

  return VerifyResult(
    totalEntries: total,
    verifiedEntries: verified,
    missing: missing,
    sizeMismatches: sizeMismatches,
    hashMismatches: hashMismatches,
    badEntries: badEntries,
    unreadable: unreadable,
    extraFiles: extraFiles,
  );
}

bool _isWithinRoot(String rootResolved, String targetResolved) {
  final sep = Platform.pathSeparator;
  final prefix = rootResolved.endsWith(sep) ? rootResolved : '$rootResolved$sep';
  return targetResolved.startsWith(prefix);
}

String _relativeTo(String rootResolved, String targetResolved) {
  final sep = Platform.pathSeparator;
  final prefix = rootResolved.endsWith(sep) ? rootResolved : '$rootResolved$sep';
  return targetResolved.substring(prefix.length).replaceAll(sep, '/');
}
