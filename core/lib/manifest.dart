/// One backed-up file as recorded in manifest.json.
class ManifestEntry {
  final String path;
  final int size;
  final int modifiedMs;
  final String sha256;

  const ManifestEntry({
    required this.path,
    required this.size,
    required this.modifiedMs,
    required this.sha256,
  });

  /// Throws [FormatException] on missing or mistyped fields, so a damaged
  /// manifest can never pass as a valid one.
  factory ManifestEntry.fromJson(Map<String, dynamic> json) {
    if (json case {
      'path': final String path,
      'size': final int size,
      'modifiedMs': final int modifiedMs,
      'sha256': final String sha256,
    } when size >= 0 && RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256)) {
      return ManifestEntry(
        path: path,
        size: size,
        modifiedMs: modifiedMs,
        sha256: sha256,
      );
    }
    throw FormatException('Bad manifest entry: $json');
  }

  Map<String, dynamic> toJson() => {
    'path': path,
    'size': size,
    'modifiedMs': modifiedMs,
    'sha256': sha256,
  };
}

class Manifest {
  static const version = 1;
  final List<ManifestEntry> entries;

  const Manifest(this.entries);

  factory Manifest.fromJson(Map<String, dynamic> json) {
    if (json case {'version': version, 'entries': final List entries}) {
      return Manifest([
        for (final e in entries)
          if (e is Map<String, dynamic>)
            ManifestEntry.fromJson(e)
          else
            throw FormatException('Bad manifest entry: $e'),
      ]);
    }
    throw const FormatException('Bad or unsupported manifest');
  }

  Map<String, dynamic> toJson() => {
    'version': version,
    'entries': [for (final e in entries) e.toJson()],
  };
}
