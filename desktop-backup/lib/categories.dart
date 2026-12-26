/// High-level categories shown in the backup selection UI.
enum FileCategory {
  images('images', 'Images'),
  videos('videos', 'Videos'),
  documents('documents', 'Documents'),
  contacts('contacts', 'Contacts'),
  audio('audio', 'Audio'),
  other('other', 'Other');

  final String id;
  final String label;
  const FileCategory(this.id, this.label);

  static FileCategory? fromId(String id) {
    for (final c in values) {
      if (c.id == id) return c;
    }
    return null;
  }
}

const _imageExtensions = <String>{
  'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'heif',
  'dng', 'raw', 'cr2', 'nef', 'arw', 'bmp', 'avif',
  'tif', 'tiff', 'svg', 'ico', 'jfif',
};

const _videoExtensions = <String>{
  'mp4', 'mp4v', 'mov', 'mkv', 'avi', '3gp', '3gpp', '3g2', '3gp2',
  'webm', 'm4v', 'wmv', 'flv', 'f4v', 'mpg', 'mpeg', 'm2v', 'mts',
  'm2ts', 'ts', 'vob', 'ogv', 'ogm', 'divx', 'xvid', 'asf', 'rm',
  'rmvb', 'mxf', 'mod', 'tod', 'dv', 'mpv', 'hevc', 'h264', 'h265',
};

const _documentExtensions = <String>{
  'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx',
  'odt', 'ods', 'odp', 'odg', 'rtf', 'txt', 'md',
  'csv', 'tsv', 'json', 'xml', 'yaml', 'yml', 'epub',
  'mobi', 'pages', 'numbers', 'key', 'tex', 'log',
};

const _contactExtensions = <String>{
  'vcf', 'vcard',
};

const _audioExtensions = <String>{
  'mp3', 'm4a', 'aac', 'wav', 'flac', 'ogg', 'opus',
  'wma', 'amr', 'mid', 'midi', 'aiff', 'alac',
};

/// Returns the normalized lowercase extension without leading dot, or `''` if
/// the path has no extension.
String fileExtension(String path) {
  final normalized = path.replaceAll('\\', '/');
  final slashIdx = normalized.lastIndexOf('/');
  final name = (slashIdx >= 0 ? normalized.substring(slashIdx + 1) : normalized).trim();
  final dotIdx = name.lastIndexOf('.');
  if (dotIdx <= 0 || dotIdx == name.length - 1) {
    return '';
  }
  return name.substring(dotIdx + 1).toLowerCase();
}

/// Returns the [FileCategory] for a filename or path based on its extension.
FileCategory categorizePath(String path) {
  final ext = fileExtension(path);
  if (ext.isEmpty) return FileCategory.other;
  if (_imageExtensions.contains(ext)) return FileCategory.images;
  if (_videoExtensions.contains(ext)) return FileCategory.videos;
  if (_documentExtensions.contains(ext)) return FileCategory.documents;
  if (_contactExtensions.contains(ext)) return FileCategory.contacts;
  if (_audioExtensions.contains(ext)) return FileCategory.audio;
  return FileCategory.other;
}
