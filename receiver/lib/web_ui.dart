import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:receiver/ui_html.dart';
import 'package:receiver/verify.dart';

/// Callback that opens a native folder picker and returns the chosen path, or
/// null if the user cancelled.
typedef FolderPicker = Future<String?> Function();

/// Localhost-only Web UI server for verifying backups without a terminal.
class WebUiServer {
  final String? initialDir;
  final bool autoStart;
  final FolderPicker _pickFolder;
  final String _token;

  HttpServer? _server;
  bool _running = false;
  String? _lastDir;
  int _progressCurrent = 0;
  int _progressTotal = 0;
  String _progressPath = '';
  VerifyResult? _lastResult;
  int _seq = 0;
  final Completer<void> _closed = Completer<void>();

  WebUiServer({
    this.initialDir,
    this.autoStart = false,
    FolderPicker? pickFolder,
    String? token,
  }) : _pickFolder = pickFolder ?? _nativePickFolder,
       _token = token ?? _generateToken() {
    _lastDir = initialDir;
  }

  String get token => _token;
  int get port => _server!.port;
  Future<void> get done => _closed.future;

  Uri get launchUri {
    final query = <String, String>{
      'token': _token,
      if (initialDir != null && initialDir!.isNotEmpty) 'dir': initialDir!,
    };
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: port,
      path: '/',
      queryParameters: query,
    );
  }

  Future<void> start({int port = 0}) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    _server = server;
    unawaited(
      server.forEach(_handleRequest).whenComplete(() {
        if (!_closed.isCompleted) _closed.complete();
      }),
    );
  }

  Future<void> stop() async {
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
      _sendJson(res, HttpStatus.forbidden, {'error': 'Invalid host header'});
      return;
    }

    final path = request.uri.path;
    final method = request.method;

    if (method == 'GET' && path == '/') {
      if (request.uri.queryParameters['token'] != _token) {
        res.statusCode = HttpStatus.forbidden;
        res.headers.contentType = ContentType.text;
        res.write('Forbidden: open this page using the Phone Backup launcher URL.');
        await res.close();
        return;
      }
      res.statusCode = HttpStatus.ok;
      res.headers.contentType = ContentType.html;
      res.write(kWebUiHtml);
      await res.close();
      return;
    }

    if (path.startsWith('/api/')) {
      if (request.headers.value('x-session-token') != _token) {
        _sendJson(res, HttpStatus.forbidden, {'error': 'Invalid session token'});
        return;
      }

      if (method == 'GET' && path == '/api/state') {
        _sendJson(res, HttpStatus.ok, _stateJson());
        return;
      }

      if (method == 'POST' && path == '/api/pick-folder') {
        try {
          final picked = await _pickFolder();
          if (picked == null || picked.isEmpty) {
            _sendJson(res, HttpStatus.ok, {'cancelled': true});
          } else {
            _sendJson(res, HttpStatus.ok, {'path': picked});
          }
        } catch (e) {
          _sendJson(res, HttpStatus.internalServerError, {'error': '$e'});
        }
        return;
      }

      if (method == 'POST' && path == '/api/verify') {
        if (_running) {
          _sendJson(res, HttpStatus.conflict, {
            'error': 'A verification is already running.',
          });
          return;
        }
        final body = await _readJsonBody(request);
        final dir = body?['dir'];
        if (dir is! String || dir.trim().isEmpty) {
          _sendJson(res, HttpStatus.badRequest, {
            'error': 'Missing backup folder path.',
          });
          return;
        }
        _startVerify(dir.trim());
        _sendJson(res, HttpStatus.accepted, {'started': true});
        return;
      }

      if (method == 'POST' && path == '/api/shutdown') {
        res.statusCode = HttpStatus.ok;
        res.headers.contentType = ContentType.json;
        res.write(jsonEncode({'stopping': true}));
        await res.close();
        unawaited(stop());
        return;
      }
    }

    _sendJson(res, HttpStatus.notFound, {'error': 'Not found'});
  }

  void _startVerify(String dir) {
    _running = true;
    _lastDir = dir;
    _progressCurrent = 0;
    _progressTotal = 0;
    _progressPath = 'Reading manifest.json…';
    unawaited(() async {
      try {
        final result = await verifyBackupDir(
          dir,
          onProgress: (current, total, relPath) {
            _progressCurrent = current;
            _progressTotal = total;
            _progressPath = relPath;
          },
        );
        _lastResult = result;
      } catch (e) {
        _lastResult = VerifyResult(fatalError: 'Unexpected error: $e');
      } finally {
        _seq++;
        _running = false;
      }
    }());
  }

  Map<String, dynamic> _stateJson() => {
    'running': _running,
    'initialDir': initialDir,
    'autoStart': autoStart,
    'lastDir': _lastDir,
    'seq': _seq,
    'progress': {
      'current': _progressCurrent,
      'total': _progressTotal,
      'path': _progressPath,
    },
    'result': _lastResult == null ? null : _resultJson(_lastResult!),
  };

  Map<String, dynamic> _resultJson(VerifyResult r) => {
    'isOk': r.isOk,
    'fatalError': r.fatalError,
    'totalEntries': r.totalEntries,
    'verifiedEntries': r.verifiedEntries,
    'missing': r.missing,
    'sizeMismatches': r.sizeMismatches,
    'hashMismatches': r.hashMismatches,
    'badEntries': r.badEntries,
    'unreadable': r.unreadable,
    'extraFiles': r.extraFiles,
  };

  bool _isAllowedHost(String? host) {
    if (host == null || _server == null) return false;
    final p = _server!.port;
    return host == '127.0.0.1:$p' || host == 'localhost:$p';
  }

  Future<Map<String, dynamic>?> _readJsonBody(HttpRequest request) async {
    try {
      final raw = await utf8.decoder.bind(request).join();
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  void _sendJson(HttpResponse res, int statusCode, Map<String, dynamic> data) {
    res.statusCode = statusCode;
    res.headers.contentType = ContentType.json;
    res.write(jsonEncode(data));
    unawaited(res.close());
  }

  static String _generateToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static Future<String?> _nativePickFolder() async {
    if (Platform.isLinux) {
      final result = await Process.run('zenity', [
        '--file-selection',
        '--directory',
        '--title=Choose Backup Folder',
      ]);
      if (result.exitCode == 0) {
        return (result.stdout as String).trim();
      }
      if (result.exitCode == 1 || result.exitCode == 5) {
        return null; // User cancelled or closed dialog.
      }
      throw ProcessException(
        'zenity',
        const ['--file-selection', '--directory'],
        (result.stderr as String).trim(),
        result.exitCode,
      );
    }
    throw UnsupportedError('Folder picker is not implemented on this OS yet.');
  }
}

/// Opens [uri] in the user's default web browser.
Future<void> openInBrowser(Uri uri) async {
  final url = uri.toString();
  if (Platform.isLinux) {
    await Process.start('xdg-open', [url], mode: ProcessStartMode.detached);
  } else if (Platform.isMacOS) {
    await Process.start('open', [url], mode: ProcessStartMode.detached);
  } else if (Platform.isWindows) {
    await Process.start('cmd', ['/c', 'start', '', url], mode: ProcessStartMode.detached);
  }
}
