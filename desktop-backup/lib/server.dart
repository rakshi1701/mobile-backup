import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:desktop_backup/backup_engine.dart';
import 'package:desktop_backup/categories.dart';
import 'package:desktop_backup/scanner.dart';
import 'package:desktop_backup/source_fs.dart';
import 'package:desktop_backup/ui_html.dart';

typedef FolderPicker = Future<String?> Function(String title);

class _DeviceSession {
  final String sourcePath;
  final ScanSummary scan;
  final Map<String, ScannedFile> byRelPath;
  final Set<String> selectedPaths;
  final int scanSeq;
  BackupResult? backupResult;
  int backupSeq = 0;

  _DeviceSession({
    required this.sourcePath,
    required this.scan,
    required this.byRelPath,
    required this.selectedPaths,
    required this.scanSeq,
  });
}

/// Localhost-only HTTP server powering the Phone Backup (USB/MTP) Web UI.
class DesktopBackupServer {
  final DeviceScanner _scanner;
  final FolderPicker _pickFolder;
  final String _token;
  final Future<int?> Function(String path)? _freeSpaceChecker;

  HttpServer? _server;
  final Completer<void> _closed = Completer<void>();

  List<DetectedDevice> _devices = const [];
  final Map<String, _DeviceSession> _sessions = {};
  String? _activeSourcePath;

  bool _scanRunning = false;
  bool _scanCancelRequested = false;
  String? _scanTargetPath;
  int _scanProgressCount = 0;
  int _scanProgressBytes = 0;
  String _scanProgressFolder = '';
  int _nextScanSeq = 0;

  bool _backupRunning = false;
  bool _backupCancelRequested = false;
  String? _backupTargetSourcePath;
  BackupProgress _backupProgress = const BackupProgress(
    currentFile: 0,
    totalFiles: 0,
    bytesCopied: 0,
    totalBytes: 0,
    currentPath: '',
    phase: 'copying',
  );
  int _nextBackupSeq = 0;

  _DeviceSession? get _activeSession =>
      _activeSourcePath == null ? null : _sessions[_activeSourcePath!];

  DesktopBackupServer({
    DeviceScanner? scanner,
    FolderPicker? pickFolder,
    String? token,
    Future<int?> Function(String path)? freeSpaceChecker,
  }) : _scanner = scanner ?? const DeviceScanner(),
       _pickFolder = pickFolder ?? _nativePickFolder,
       _token = token ?? _generateToken(),
       _freeSpaceChecker = freeSpaceChecker;

  String get token => _token;
  int get port => _server!.port;
  Future<void> get done => _closed.future;

  Uri get launchUri => Uri(
    scheme: 'http',
    host: '127.0.0.1',
    port: port,
    path: '/',
    queryParameters: {'token': _token},
  );

  Future<void> start({int port = 0}) async {
    _devices = await _scanner.detectDevices();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _server = server;
    unawaited(
      server.forEach(_handleRequest).whenComplete(() {
        if (!_closed.isCompleted) _closed.complete();
      }),
    );
  }

  Future<void> stop() async {
    _scanCancelRequested = true;
    _backupCancelRequested = true;
    final server = _server;
    _server = null;
    if (server != null) {
      await server.close(force: true);
    }
    if (!_closed.isCompleted) _closed.complete();
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final res = request.response;
    res.headers.set('Cache-Control', 'no-store');
    res.headers.set('X-Content-Type-Options', 'nosniff');
    res.headers.set('Referrer-Policy', 'no-referrer');

    if (!_isAllowedHost(request.headers.value(HttpHeaders.hostHeader))) {
      await _sendJson(res, HttpStatus.forbidden, {'error': 'Invalid host header'});
      return;
    }

    final path = request.uri.path;
    final method = request.method;

    if (method == 'GET' && path == '/') {
      if (request.uri.queryParameters['token'] != _token) {
        res.statusCode = HttpStatus.forbidden;
        res.headers.contentType = ContentType.text;
        res.write('Forbidden: open this page using the Phone Backup (USB) launcher.');
        await res.close();
        return;
      }
      res.statusCode = HttpStatus.ok;
      res.headers.contentType = ContentType.html;
      res.write(kDesktopBackupHtml);
      await res.close();
      return;
    }

    if (!path.startsWith('/api/')) {
      await _sendJson(res, HttpStatus.notFound, {'error': 'Not found'});
      return;
    }

    if ((method == 'GET' || method == 'HEAD') && path == '/api/media') {
      final qToken = request.uri.queryParameters['token'];
      final hToken = request.headers.value('x-session-token');
      if (qToken != _token && hToken != _token) {
        await _sendJson(res, HttpStatus.forbidden, {'error': 'Invalid session token'});
        return;
      }
      final relPath = request.uri.queryParameters['path'];
      if (relPath == null || relPath.isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing path.'});
        return;
      }
      final fileInfo = _activeSession?.byRelPath[relPath];
      if (fileInfo == null) {
        await _sendJson(res, HttpStatus.notFound, {'error': 'File not in current scan.'});
        return;
      }
      await _serveMedia(
        request,
        fileInfo,
        download: request.uri.queryParameters['download'] == '1',
        headOnly: method == 'HEAD',
      );
      return;
    }

    if (request.headers.value('x-session-token') != _token) {
      await _sendJson(res, HttpStatus.forbidden, {'error': 'Invalid session token'});
      return;
    }

    if (method == 'GET' && path == '/api/state') {
      await _sendJson(res, HttpStatus.ok, _stateJson());
      return;
    }

    if (method == 'POST' && path == '/api/devices/refresh') {
      _devices = await _scanner.detectDevices();
      _pruneDisconnectedSessions();
      await _sendJson(res, HttpStatus.ok, {
        'devices': [for (final d in _devices) d.toJson()],
      });
      return;
    }

    if (method == 'POST' && path == '/api/devices/disconnect') {
      if (_scanRunning || _backupRunning) {
        await _sendJson(res, HttpStatus.conflict, {
          'error': 'Wait for the current scan or backup to finish before disconnecting.',
        });
        return;
      }
      final body = await _readJsonBody(request);
      final deviceId = body?['deviceId'] as String?;
      final rootPath = body?['rootPath'] as String?;
      if ((deviceId == null || deviceId.isEmpty) &&
          (rootPath == null || rootPath.isEmpty)) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing deviceId or rootPath.'});
        return;
      }

      DetectedDevice? target;
      for (final d in _devices) {
        if ((deviceId != null && d.id == deviceId) ||
            (rootPath != null && d.rootPath == rootPath)) {
          target = d;
          break;
        }
      }

      var unmounted = false;
      String? unmountWarning;
      final unmountPath = target?.rootPath ?? rootPath;
      if (Platform.isLinux &&
          unmountPath != null &&
          (unmountPath.contains('/mtp:') || unmountPath.contains('/gvfs/'))) {
        final gio = await _which('gio');
        if (gio != null) {
          final result = await Process.run(gio, ['mount', '-u', unmountPath]);
          if (result.exitCode == 0) {
            unmounted = true;
          } else {
            final err = (result.stderr as String).trim();
            unmountWarning = err.isEmpty ? 'Could not unmount device (it may be busy).' : err;
          }
        } else {
          unmountWarning = '`gio` is not available to unmount automatically.';
        }
      }

      // Drop cached sessions for this device.
      final removeKeys = <String>[];
      for (final key in _sessions.keys) {
        final matchesDevice = target != null
            ? _sourceBelongsToDevice(key, target)
            : (unmountPath != null &&
                (key == _normalizeSourcePath(unmountPath) ||
                    key.startsWith('${_normalizeSourcePath(unmountPath)}/')));
        if (matchesDevice) {
          removeKeys.add(key);
        }
      }
      for (final key in removeKeys) {
        _sessions.remove(key);
        if (_activeSourcePath == key) {
          _activeSourcePath = _sessions.isNotEmpty ? _sessions.keys.first : null;
        }
      }

      _devices = await _scanner.detectDevices();
      _pruneDisconnectedSessions();

      await _sendJson(res, HttpStatus.ok, {
        'disconnected': true,
        'unmounted': unmounted,
        'warning': unmountWarning,
        'clearedSessions': removeKeys.length,
        'state': _stateJson(),
      });
      return;
    }

    if (method == 'POST' && path == '/api/source/activate') {
      if (_scanRunning || _backupRunning) {
        await _sendJson(res, HttpStatus.conflict, {
          'error': 'Wait for the current operation to finish before switching devices.',
        });
        return;
      }
      final body = await _readJsonBody(request);
      final sourcePath = body?['sourcePath'];
      if (sourcePath is! String || sourcePath.trim().isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing sourcePath.'});
        return;
      }
      _devices = await _scanner.detectDevices();
      _pruneDisconnectedSessions();
      _activeSourcePath = _normalizeSourcePath(sourcePath.trim());
      await _sendJson(res, HttpStatus.ok, _stateJson());
      return;
    }

    if (method == 'POST' && path == '/api/pick-folder') {
      final body = await _readJsonBody(request);
      final title = (body?['title'] is String && (body!['title'] as String).isNotEmpty)
          ? body['title'] as String
          : 'Choose Folder';
      try {
        final picked = await _pickFolder(title);
        if (picked == null || picked.isEmpty) {
          await _sendJson(res, HttpStatus.ok, {'cancelled': true});
        } else {
          await _sendJson(res, HttpStatus.ok, {'path': picked});
        }
      } catch (e) {
        await _sendJson(res, HttpStatus.internalServerError, {'error': '$e'});
      }
      return;
    }

    if (method == 'POST' && path == '/api/free-space') {
      final body = await _readJsonBody(request);
      final target = body?['path'];
      if (target is! String || target.trim().isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing path'});
        return;
      }
      final checker = _freeSpaceChecker ?? getAvailableBytes;
      final probe = await _existingAncestor(target.trim());
      final bytes = probe == null ? null : await checker(probe);
      await _sendJson(res, HttpStatus.ok, {'availableBytes': bytes});
      return;
    }

    if (method == 'POST' && path == '/api/scan') {
      if (_scanRunning || _backupRunning) {
        await _sendJson(res, HttpStatus.conflict, {'error': 'An operation is already running.'});
        return;
      }
      final body = await _readJsonBody(request);
      final sourcePath = body?['sourcePath'];
      if (sourcePath is! String || sourcePath.trim().isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing sourcePath.'});
        return;
      }
      final includeHidden = body?['includeHidden'] == true;
      _startScan(sourcePath.trim(), includeHidden: includeHidden);
      await _sendJson(res, HttpStatus.accepted, {'started': true});
      return;
    }

    if (method == 'POST' && path == '/api/scan/cancel') {
      _scanCancelRequested = true;
      await _sendJson(res, HttpStatus.ok, {'cancelling': true});
      return;
    }

    if (method == 'GET' && path == '/api/folders') {
      final category = FileCategory.fromId(request.uri.queryParameters['category'] ?? '');
      if (category == null) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Invalid category.'});
        return;
      }
      await _sendJson(res, HttpStatus.ok, _foldersJson(category));
      return;
    }

    if (method == 'GET' && path == '/api/files') {
      final category = FileCategory.fromId(request.uri.queryParameters['category'] ?? '');
      if (category == null) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Invalid category.'});
        return;
      }
      final folder = request.uri.queryParameters['folder'];
      final query = (request.uri.queryParameters['query'] ?? '').toLowerCase();
      final ext = (request.uri.queryParameters['ext'] ?? '').toLowerCase().trim();
      final sort = request.uri.queryParameters['sort'] ?? 'name_asc';
      final selectedFilter = request.uri.queryParameters['selected'] ?? 'all';
      final offset = int.tryParse(request.uri.queryParameters['offset'] ?? '0') ?? 0;
      final limit = (int.tryParse(request.uri.queryParameters['limit'] ?? '100') ?? 100)
          .clamp(1, 500);
      await _sendJson(
        res,
        HttpStatus.ok,
        _filesJson(category, folder, query, ext, sort, selectedFilter, offset, limit),
      );
      return;
    }

    if (method == 'POST' && path == '/api/selection') {
      if (_backupRunning) {
        await _sendJson(res, HttpStatus.conflict, {
          'error': 'Cannot change selection while backup is running.',
        });
        return;
      }
      final body = await _readJsonBody(request);
      if (body == null || !_applySelection(body)) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Invalid selection payload.'});
        return;
      }
      await _sendJson(res, HttpStatus.ok, _selectionTotalsJson());
      return;
    }

    if (method == 'POST' && path == '/api/backup') {
      if (_scanRunning || _backupRunning) {
        await _sendJson(res, HttpStatus.conflict, {'error': 'An operation is already running.'});
        return;
      }
      final session = _activeSession;
      if (session == null || session.selectedPaths.isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Select at least one file first.'});
        return;
      }
      final body = await _readJsonBody(request);
      final dest = body?['destination'];
      if (dest is! String || dest.trim().isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing destination folder.'});
        return;
      }
      final layout = BackupLayout.fromId(body?['layout'] as String?);
      final verify = body?['verifyAfterCopy'] != false;
      _startBackup(session, dest.trim(), layout: layout, verifyAfterCopy: verify);
      await _sendJson(res, HttpStatus.accepted, {'started': true});
      return;
    }

    if (method == 'POST' && path == '/api/backup/cancel') {
      _backupCancelRequested = true;
      await _sendJson(res, HttpStatus.ok, {'cancelling': true});
      return;
    }

    if (method == 'POST' && path == '/api/open-external') {
      final body = await _readJsonBody(request);
      final relPath = body?['path'];
      if (relPath is! String || relPath.isEmpty) {
        await _sendJson(res, HttpStatus.badRequest, {'error': 'Missing path.'});
        return;
      }
      final fileInfo = _activeSession?.byRelPath[relPath];
      if (fileInfo == null) {
        await _sendJson(res, HttpStatus.notFound, {'error': 'File not in current scan.'});
        return;
      }
      try {
        final player = await _openExternally(fileInfo, _scanner.backend);
        await _sendJson(res, HttpStatus.ok, {'opened': true, 'player': player});
      } catch (e) {
        await _sendJson(res, HttpStatus.internalServerError, {
          'error': 'Could not open file externally: $e',
        });
      }
      return;
    }

    if (method == 'POST' && path == '/api/shutdown') {
      await _sendJson(res, HttpStatus.ok, {'stopping': true});
      unawaited(stop());
      return;
    }

    await _sendJson(res, HttpStatus.notFound, {'error': 'Not found'});
  }

  void _startScan(String sourcePath, {required bool includeHidden}) {
    final normalized = _normalizeSourcePath(sourcePath);
    _activeSourcePath = normalized;
    _scanTargetPath = normalized;
    _scanRunning = true;
    _scanCancelRequested = false;
    _scanProgressCount = 0;
    _scanProgressBytes = 0;
    _scanProgressFolder = 'Starting…';

    unawaited(() async {
      try {
        _devices = await _scanner.detectDevices();
        _pruneDisconnectedSessions(keepPath: normalized);

        final summary = await _scanner.scan(
          normalized,
          includeHidden: includeHidden,
          isCancelled: () => _scanCancelRequested,
          onProgress: (count, bytes, folder) {
            _scanProgressCount = count;
            _scanProgressBytes = bytes;
            _scanProgressFolder = folder;
          },
        );
        final byRelPath = <String, ScannedFile>{};
        final selected = <String>{};
        for (final f in summary.files) {
          byRelPath[f.relativePath] = f;
          // Pre-select main categories: Images, Videos, Documents, Contacts.
          if (f.category == FileCategory.images ||
              f.category == FileCategory.videos ||
              f.category == FileCategory.documents ||
              f.category == FileCategory.contacts) {
            selected.add(f.relativePath);
          }
        }
        _nextScanSeq++;
        _sessions[normalized] = _DeviceSession(
          sourcePath: normalized,
          scan: summary,
          byRelPath: byRelPath,
          selectedPaths: selected,
          scanSeq: _nextScanSeq,
        );
      } catch (e) {
        _nextScanSeq++;
        _sessions[normalized] = _DeviceSession(
          sourcePath: normalized,
          scan: ScanSummary(
            sourcePath: normalized,
            files: const [],
            unreadable: ['Unexpected scan error: $e'],
          ),
          byRelPath: {},
          selectedPaths: {},
          scanSeq: _nextScanSeq,
        );
      } finally {
        _scanTargetPath = null;
        _scanRunning = false;
      }
    }());
  }

  void _startBackup(
    _DeviceSession session,
    String destination, {
    required BackupLayout layout,
    required bool verifyAfterCopy,
  }) {
    final chosen = [
      for (final f in session.scan.files)
        if (session.selectedPaths.contains(f.relativePath)) f,
    ];
    _backupRunning = true;
    _backupCancelRequested = false;
    _backupTargetSourcePath = session.sourcePath;
    _backupProgress = BackupProgress(
      currentFile: 0,
      totalFiles: chosen.length,
      bytesCopied: 0,
      totalBytes: chosen.fold<int>(0, (sum, f) => sum + f.size),
      currentPath: 'Starting…',
      phase: 'copying',
    );

    unawaited(() async {
      try {
        session.backupResult = await runBackup(
          files: chosen,
          destination: destination,
          layout: layout,
          verifyAfterCopy: verifyAfterCopy,
          isCancelled: () => _backupCancelRequested,
          freeSpaceChecker: _freeSpaceChecker,
          sourceBackend: _scanner.backend,
          onProgress: (p) {
            _backupProgress = p;
          },
        );
      } catch (e) {
        session.backupResult = BackupResult(
          destination: destination,
          totalSelected: chosen.length,
          fatalError: 'Unexpected backup error: $e',
        );
      } finally {
        _nextBackupSeq++;
        session.backupSeq = _nextBackupSeq;
        _backupTargetSourcePath = null;
        _backupRunning = false;
      }
    }());
  }

  bool _applySelection(Map<String, dynamic> body) {
    final session = _activeSession;
    if (session == null) return false;
    final action = body['action'];
    final files = session.scan.files;
    final selectedPaths = session.selectedPaths;

    if (action == 'all') {
      final selected = body['selected'] == true;
      if (selected) {
        selectedPaths.addAll(session.byRelPath.keys);
      } else {
        selectedPaths.clear();
      }
      return true;
    }

    if (action == 'main') {
      selectedPaths.clear();
      for (final f in files) {
        if (f.category == FileCategory.images ||
            f.category == FileCategory.videos ||
            f.category == FileCategory.documents ||
            f.category == FileCategory.contacts) {
          selectedPaths.add(f.relativePath);
        }
      }
      return true;
    }

    if (action == 'category') {
      final category = FileCategory.fromId(body['category'] as String? ?? '');
      if (category == null) return false;
      final selected = body['selected'] == true;
      for (final f in files) {
        if (f.category != category) continue;
        if (selected) {
          selectedPaths.add(f.relativePath);
        } else {
          selectedPaths.remove(f.relativePath);
        }
      }
      return true;
    }

    if (action == 'folder') {
      final category = FileCategory.fromId(body['category'] as String? ?? '');
      final folder = body['folder'];
      if (category == null || folder is! String) return false;
      final selected = body['selected'] == true;
      for (final f in files) {
        if (f.category != category || f.folder != folder) continue;
        if (selected) {
          selectedPaths.add(f.relativePath);
        } else {
          selectedPaths.remove(f.relativePath);
        }
      }
      return true;
    }

    if (action == 'files') {
      final paths = body['paths'];
      if (paths is! List) return false;
      final selected = body['selected'] == true;
      for (final p in paths) {
        if (p is String && session.byRelPath.containsKey(p)) {
          if (selected) {
            selectedPaths.add(p);
          } else {
            selectedPaths.remove(p);
          }
        }
      }
      return true;
    }

    return false;
  }

  /// Drops cached sessions for MTP devices that are no longer connected.
  /// Manual local folder sessions are left intact.
  void _pruneDisconnectedSessions({String? keepPath}) {
    final toRemove = <String>[];
    for (final sourcePath in _sessions.keys) {
      if (sourcePath == keepPath || sourcePath == _backupTargetSourcePath) continue;
      final isMtpSession = sourcePath.startsWith('mtp://') || sourcePath.contains('/mtp:');
      if (!isMtpSession) continue;
      final stillConnected = _devices.any((d) => _sourceBelongsToDevice(sourcePath, d));
      if (!stillConnected) {
        toRemove.add(sourcePath);
      }
    }
    for (final key in toRemove) {
      _sessions.remove(key);
      if (_activeSourcePath == key) {
        _activeSourcePath = _sessions.isNotEmpty ? _sessions.keys.first : null;
      }
    }
  }

  static bool _sourceBelongsToDevice(String sourcePath, DetectedDevice device) {
    if (device.rootPath.startsWith('mtp://')) {
      final prefix = 'mtp://${device.id}|';
      return sourcePath.startsWith(prefix);
    }
    final root = _normalizeSourcePath(device.rootPath);
    return sourcePath == root || sourcePath.startsWith('$root/');
  }

  static String _normalizeSourcePath(String path) {
    if (path.startsWith('mtp://')) return path;
    if (path.length > 1 && (path.endsWith('/') || path.endsWith('\\'))) {
      if (path.length == 3 && path[1] == ':') return path;
      return path.substring(0, path.length - 1);
    }
    return path;
  }

  Map<String, dynamic> _stateJson() {
    final session = _activeSession;
    final files = session?.scan.files ?? const <ScannedFile>[];
    final selectedPaths = session?.selectedPaths ?? const <String>{};
    final totalCounts = <FileCategory, int>{for (final c in FileCategory.values) c: 0};
    final totalBytesMap = <FileCategory, int>{for (final c in FileCategory.values) c: 0};
    final selCounts = <FileCategory, int>{for (final c in FileCategory.values) c: 0};
    final selBytesMap = <FileCategory, int>{for (final c in FileCategory.values) c: 0};

    var totalFiles = 0;
    var totalBytes = 0;
    var selectedCount = 0;
    var selectedBytes = 0;

    for (final f in files) {
      totalFiles++;
      totalBytes += f.size;
      totalCounts[f.category] = totalCounts[f.category]! + 1;
      totalBytesMap[f.category] = totalBytesMap[f.category]! + f.size;
      if (selectedPaths.contains(f.relativePath)) {
        selectedCount++;
        selectedBytes += f.size;
        selCounts[f.category] = selCounts[f.category]! + 1;
        selBytesMap[f.category] = selBytesMap[f.category]! + f.size;
      }
    }

    return {
      'devices': [for (final d in _devices) d.toJson()],
      'activeSourcePath': _activeSourcePath,
      'scannedSources': {
        for (final entry in _sessions.entries)
          entry.key: {
            'fileCount': entry.value.scan.files.length,
            'selectedCount': entry.value.selectedPaths.length,
            'scanSeq': entry.value.scanSeq,
          },
      },
      'scanRunning': _scanRunning,
      'scanTargetPath': _scanTargetPath,
      'scanSeq': session?.scanSeq ?? 0,
      'scanProgress': {
        'count': _scanProgressCount,
        'bytes': _scanProgressBytes,
        'folder': _scanProgressFolder,
      },
      'hasScan': session != null,
      'scanCancelled': session?.scan.cancelled ?? false,
      'scanUnreadable': session?.scan.unreadable ?? const <String>[],
      'totalFiles': totalFiles,
      'totalBytes': totalBytes,
      'selectedCount': selectedCount,
      'selectedBytes': selectedBytes,
      'categories': [
        for (final c in FileCategory.values)
          {
            'id': c.id,
            'label': c.label,
            'totalCount': totalCounts[c],
            'totalBytes': totalBytesMap[c],
            'selectedCount': selCounts[c],
            'selectedBytes': selBytesMap[c],
          },
      ],
      'backupRunning': _backupRunning,
      'backupSeq': session?.backupSeq ?? 0,
      'backupProgress': _backupProgress.toJson(),
      'backupResult': session?.backupResult?.toJson(),
    };
  }

  Map<String, dynamic> _selectionTotalsJson() {
    final session = _activeSession;
    if (session == null) return {'selectedCount': 0, 'selectedBytes': 0};
    var count = 0;
    var bytes = 0;
    for (final path in session.selectedPaths) {
      final f = session.byRelPath[path];
      if (f != null) {
        count++;
        bytes += f.size;
      }
    }
    return {'selectedCount': count, 'selectedBytes': bytes};
  }

  Map<String, dynamic> _foldersJson(FileCategory category) {
    final session = _activeSession;
    final files = session?.scan.files ?? const <ScannedFile>[];
    final selectedPaths = session?.selectedPaths ?? const <String>{};
    final totals = <String, int>{};
    final selected = <String, int>{};
    var catTotal = 0;

    for (final f in files) {
      if (f.category != category) continue;
      catTotal++;
      totals[f.folder] = (totals[f.folder] ?? 0) + 1;
      if (selectedPaths.contains(f.relativePath)) {
        selected[f.folder] = (selected[f.folder] ?? 0) + 1;
      }
    }

    final names = totals.keys.toList()..sort();
    return {
      'totalCount': catTotal,
      'folders': [
        for (final name in names)
          {
            'folder': name,
            'totalCount': totals[name],
            'selectedCount': selected[name] ?? 0,
          },
      ],
    };
  }

  Map<String, dynamic> _filesJson(
    FileCategory category,
    String? folder,
    String query,
    String extFilter,
    String sort,
    String selectedFilter,
    int offset,
    int limit,
  ) {
    final session = _activeSession;
    final files = session?.scan.files ?? const <ScannedFile>[];
    final selectedPaths = session?.selectedPaths ?? const <String>{};
    final extCounts = <String, int>{};
    final matched = <ScannedFile>[];

    for (final f in files) {
      if (f.category != category) continue;
      if (folder != null && f.folder != folder) continue;
      final ext = fileExtension(f.name);
      if (ext.isNotEmpty) {
        extCounts[ext] = (extCounts[ext] ?? 0) + 1;
      }
      if (extFilter.isNotEmpty && ext != extFilter) continue;
      final isSelected = selectedPaths.contains(f.relativePath);
      if (selectedFilter == 'yes' && !isSelected) continue;
      if (selectedFilter == 'no' && isSelected) continue;
      if (query.isNotEmpty &&
          !f.name.toLowerCase().contains(query) &&
          !f.folder.toLowerCase().contains(query)) {
        continue;
      }
      matched.add(f);
    }

    switch (sort) {
      case 'name_desc':
        matched.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
      case 'date_desc':
        matched.sort((a, b) => b.modifiedMs.compareTo(a.modifiedMs));
      case 'date_asc':
        matched.sort((a, b) => a.modifiedMs.compareTo(b.modifiedMs));
      case 'size_desc':
        matched.sort((a, b) => b.size.compareTo(a.size));
      case 'size_asc':
        matched.sort((a, b) => a.size.compareTo(b.size));
      default:
        matched.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

    final extKeys = extCounts.keys.toList()
      ..sort((a, b) => extCounts[b]!.compareTo(extCounts[a]!));

    final safeOffset = offset.clamp(0, matched.length);
    final end = (safeOffset + limit).clamp(safeOffset, matched.length);
    final slice = matched.sublist(safeOffset, end);
    return {
      'total': matched.length,
      'offset': safeOffset,
      'extensions': [
        for (final k in extKeys) {'ext': k, 'count': extCounts[k]},
      ],
      'files': [
        for (final f in slice) f.toJson(selected: selectedPaths.contains(f.relativePath)),
      ],
    };
  }

  bool _isAllowedHost(String? host) {
    if (host == null || _server == null) return false;
    final p = _server!.port;
    return host == '127.0.0.1:$p' || host == 'localhost:$p';
  }

  Future<void> _serveMedia(
    HttpRequest request,
    ScannedFile fileInfo, {
    required bool download,
    bool headOnly = false,
  }) async {
    final res = request.response;
    final activeBackend = _scanner.backend;

    int totalLength;
    try {
      totalLength = fileInfo.fullPath.startsWith('mtp://')
          ? fileInfo.size
          : await activeBackend.statSize(fileInfo.fullPath);
    } on FileSystemException catch (e) {
      await _sendJson(res, HttpStatus.notFound, {'error': 'File no longer accessible: ${e.message}'});
      return;
    }

    final mime = _mimeTypeFor(fileInfo.name);
    res.headers.set(HttpHeaders.contentTypeHeader, mime);
    res.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
    res.headers.set('X-Content-Type-Options', 'nosniff');
    res.headers.set('Cache-Control', 'no-store');
    if (download || mime == 'application/octet-stream') {
      final safeName = fileInfo.name.replaceAll('"', '_').replaceAll('\r', '').replaceAll('\n', '');
      res.headers.set('Content-Disposition', 'attachment; filename="$safeName"');
    } else if (mime == 'image/svg+xml' || mime.startsWith('text/')) {
      res.headers.set('Content-Security-Policy', 'sandbox');
    }

    // Cap open-ended streaming ranges (e.g. `bytes=0-`) so a single HTTP request
    // never monopolizes the slow USB/MTP bus and blocks seeks or closing.
    const maxMediaChunk = 2 * 1024 * 1024;
    final isStreamMedia = mime.startsWith('video/') || mime.startsWith('audio/');
    final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
    var start = 0;
    var end = totalLength - 1;
    var isPartial = false;

    if (rangeHeader != null && rangeHeader.startsWith('bytes=') && totalLength > 0) {
      final spec = rangeHeader.substring('bytes='.length).split(',').first.trim();
      final match = RegExp(r'^(\d*)-(\d*)$').firstMatch(spec);
      if (match != null) {
        final sStr = match.group(1)!;
        final eStr = match.group(2)!;
        if (sStr.isNotEmpty) {
          start = int.parse(sStr);
          if (eStr.isNotEmpty) {
            end = int.parse(eStr);
          } else if (isStreamMedia && !download) {
            end = (start + maxMediaChunk - 1).clamp(start, totalLength - 1);
          } else {
            end = totalLength - 1;
          }
        } else if (eStr.isNotEmpty) {
          final suffix = int.parse(eStr);
          start = (totalLength - suffix).clamp(0, totalLength - 1);
          end = totalLength - 1;
        }
        if (start >= totalLength || start > end) {
          res.statusCode = HttpStatus.requestedRangeNotSatisfiable;
          res.headers.set('Content-Range', 'bytes */$totalLength');
          await res.close();
          return;
        }
        end = end.clamp(start, totalLength - 1);
        isPartial = true;
      }
    }

    final contentLength = totalLength == 0 ? 0 : (end - start + 1);
    res.statusCode = isPartial ? HttpStatus.partialContent : HttpStatus.ok;
    res.contentLength = contentLength;
    if (isPartial) {
      res.headers.set('Content-Range', 'bytes $start-$end/$totalLength');
    }

    if (headOnly || contentLength == 0) {
      await res.close();
      return;
    }

    try {
      await res.addStream(activeBackend.openRead(fileInfo.fullPath, start, end + 1));
    } on HttpException {
      // Client cancelled seek or closed player.
    } on FileSystemException {
      // Phone disconnected or file became unreadable mid-stream.
    } finally {
      try {
        await res.close();
      } catch (_) {}
    }
  }

  static Future<String> _openExternally(
    ScannedFile fileInfo,
    SourceBackend backend,
  ) async {
    var openPath = fileInfo.fullPath;
    if (openPath.startsWith('mtp://')) {
      // Copy a read-only preview into system temp so Windows apps can open it.
      final tempDir = await Directory.systemTemp.createTemp('phonebackup_preview_');
      final safeName = fileInfo.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final previewFile = File('${tempDir.path}${Platform.pathSeparator}$safeName');
      final raf = await previewFile.open(mode: FileMode.write);
      try {
        await for (final chunk in backend.openRead(openPath)) {
          await raf.writeFrom(chunk);
        }
      } finally {
        await raf.close();
      }
      openPath = previewFile.path;
    } else if (!await File(openPath).exists()) {
      throw FileSystemException('File not found', openPath);
    }

    if (Platform.isLinux) {
      if (fileInfo.category == FileCategory.videos ||
          fileInfo.category == FileCategory.audio) {
        for (final player in const ['vlc', 'mpv', 'totem']) {
          final bin = await _which(player);
          if (bin != null) {
            await Process.start(bin, [openPath], mode: ProcessStartMode.detached);
            return player;
          }
        }
      }
      if (await _which('gio') != null) {
        await Process.start('gio', ['open', openPath], mode: ProcessStartMode.detached);
        return 'gio';
      }
      await Process.start('xdg-open', [openPath], mode: ProcessStartMode.detached);
      return 'xdg-open';
    }
    if (Platform.isMacOS) {
      await Process.start('open', [openPath], mode: ProcessStartMode.detached);
      return 'open';
    }
    if (Platform.isWindows) {
      await Process.start('cmd', ['/c', 'start', '', openPath], mode: ProcessStartMode.detached);
      return 'start';
    }
    throw UnsupportedError('External viewer not supported on this OS.');
  }

  static String _mimeTypeFor(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'application/octet-stream';
    switch (name.substring(dot + 1).toLowerCase()) {
      case 'jpg':
      case 'jpeg':
      case 'jfif':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'bmp':
        return 'image/bmp';
      case 'svg':
        return 'image/svg+xml';
      case 'avif':
        return 'image/avif';
      case 'ico':
        return 'image/x-icon';
      case 'tif':
      case 'tiff':
        return 'image/tiff';
      case 'heic':
      case 'heif':
        return 'image/heic';
      case 'mp4':
      case 'mp4v':
      case 'm4v':
        return 'video/mp4';
      case 'webm':
        return 'video/webm';
      case 'mov':
        return 'video/quicktime';
      case 'mkv':
        return 'video/x-matroska';
      case '3gp':
      case '3gpp':
      case '3g2':
      case '3gp2':
        return 'video/3gpp';
      case 'ogv':
      case 'ogm':
        return 'video/ogg';
      case 'avi':
      case 'divx':
      case 'xvid':
        return 'video/x-msvideo';
      case 'flv':
      case 'f4v':
        return 'video/x-flv';
      case 'mp3':
        return 'audio/mpeg';
      case 'm4a':
        return 'audio/mp4';
      case 'aac':
        return 'audio/aac';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
      case 'opus':
        return 'audio/ogg';
      case 'flac':
        return 'audio/flac';
      case 'pdf':
        return 'application/pdf';
      case 'txt':
      case 'md':
      case 'log':
      case 'csv':
      case 'tsv':
      case 'json':
      case 'xml':
      case 'yaml':
      case 'yml':
      case 'vcf':
      case 'vcard':
        return 'text/plain; charset=utf-8';
      default:
        return 'application/octet-stream';
    }
  }

  Future<Map<String, dynamic>?> _readJsonBody(HttpRequest request) async {
    try {
      final raw = await utf8.decoder.bind(request).join();
      if (raw.trim().isEmpty) return {};
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> _sendJson(HttpResponse res, int statusCode, Map<String, dynamic> data) async {
    res.statusCode = statusCode;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(data));
    await res.close();
  }

  static Future<String?> _existingAncestor(String path) async {
    var current = Directory(path);
    for (var i = 0; i < 32; i++) {
      if (await current.exists()) return current.path;
      final parent = current.parent;
      if (parent.path == current.path) return null;
      current = parent;
    }
    return null;
  }

  static String _generateToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static Future<String?> _nativePickFolder(String title) async {
    if (Platform.isLinux) {
      final result = await Process.run('zenity', [
        '--file-selection',
        '--directory',
        '--title=$title',
      ]);
      if (result.exitCode == 0) {
        return (result.stdout as String).trim();
      }
      if (result.exitCode == 1 || result.exitCode == 5) {
        return null;
      }
      throw ProcessException(
        'zenity',
        const ['--file-selection', '--directory'],
        (result.stderr as String).trim(),
        result.exitCode,
      );
    }
    if (Platform.isWindows) {
      final escapedTitle = title.replaceAll("'", "''");
      final script =
          "Add-Type -AssemblyName System.Windows.Forms; "
          "\$d = New-Object System.Windows.Forms.FolderBrowserDialog; "
          "\$d.Description = '$escapedTitle'; "
          "\$d.ShowNewFolderButton = \$true; "
          "if (\$d.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { Write-Output \$d.SelectedPath }";
      final result = await Process.run('powershell', [
        '-NoProfile',
        '-STA',
        '-NonInteractive',
        '-Command',
        script,
      ]);
      if (result.exitCode != 0) {
        throw ProcessException(
          'powershell',
          const ['FolderBrowserDialog'],
          (result.stderr as String).trim(),
          result.exitCode,
        );
      }
      final picked = (result.stdout as String).trim();
      return picked.isEmpty ? null : picked;
    }
    throw UnsupportedError('Folder picker is not implemented on this OS yet.');
  }
}

Future<void> openInBrowser(Uri uri) async {
  final url = uri.toString();
  if (Platform.isLinux) {
    // Prefer a standalone Chromium/Chrome app window so it opens visibly as
    // its own desktop window instead of a hidden tab behind another window.
    for (final bin in const [
      'google-chrome-stable',
      'google-chrome',
      'chromium',
      'chromium-browser',
      'brave-browser',
    ]) {
      final path = await _which(bin);
      if (path != null) {
        await Process.start(
          path,
          ['--new-window', '--app=$url'],
          mode: ProcessStartMode.detached,
        );
        return;
      }
    }
    if (await _which('gio') != null) {
      await Process.start('gio', ['open', url], mode: ProcessStartMode.detached);
      return;
    }
    await Process.start('xdg-open', [url], mode: ProcessStartMode.detached);
  } else if (Platform.isMacOS) {
    await Process.start('open', [url], mode: ProcessStartMode.detached);
  } else if (Platform.isWindows) {
    await Process.start('cmd', ['/c', 'start', '', url], mode: ProcessStartMode.detached);
  }
}

Future<String?> _which(String command) async {
  try {
    final result = await Process.run('which', [command]);
    if (result.exitCode != 0) return null;
    final path = (result.stdout as String).trim();
    return path.isEmpty ? null : path;
  } on ProcessException {
    return null;
  }
}
