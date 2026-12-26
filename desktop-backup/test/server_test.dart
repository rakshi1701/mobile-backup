import 'dart:convert';
import 'dart:io';

import 'package:desktop_backup/scanner.dart';
import 'package:desktop_backup/server.dart';
import 'package:test/test.dart';

Future<HttpClientResponse> _get(Uri uri, {String? token}) async {
  final client = HttpClient();
  final req = await client.getUrl(uri);
  if (token != null) req.headers.set('X-Session-Token', token);
  final res = await req.close();
  client.close();
  return res;
}

Future<HttpClientResponse> _post(
  Uri uri, {
  String? token,
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  final req = await client.postUrl(uri);
  if (token != null) req.headers.set('X-Session-Token', token);
  if (body != null) {
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(body));
  }
  final res = await req.close();
  client.close();
  return res;
}

Future<Map<String, dynamic>> _readJson(HttpClientResponse res) async {
  return jsonDecode(await utf8.decoder.bind(res).join()) as Map<String, dynamic>;
}

void main() {
  late Directory gvfs;
  late Directory src;
  late Directory dst;
  late DesktopBackupServer server;

  setUp(() async {
    gvfs = await Directory.systemTemp.createTemp('db_gvfs_');
    src = Directory('${gvfs.path}/mtp:host=Android_Pixel_1234/Internal storage')
      ..createSync(recursive: true);
    dst = await Directory.systemTemp.createTemp('db_out_');

    await (File('${src.path}/DCIM/a.jpg')..createSync(recursive: true)).writeAsString('img');
    await (File('${src.path}/Movies/b.mp4')..createSync(recursive: true)).writeAsString('vid');
    await (File('${src.path}/Download/c.pdf')..createSync(recursive: true)).writeAsString('doc');
    await (File('${src.path}/Download/contacts.vcf')..createSync(recursive: true)).writeAsString('BEGIN:VCARD\nEND:VCARD');
    await (File('${src.path}/Music/d.mp3')..createSync(recursive: true)).writeAsString('aud');

    server = DesktopBackupServer(
      token: 'tok123',
      scanner: DeviceScanner(gvfsDirOverride: gvfs.path),
      pickFolder: (_) async => dst.path,
      freeSpaceChecker: (_) async => 10 * 1024 * 1024,
    );
    await server.start();
  });

  tearDown(() async {
    await server.stop();
    if (await gvfs.exists()) await gvfs.delete(recursive: true);
    if (await dst.exists()) await dst.delete(recursive: true);
  });

  test('full flow: token check -> detect -> scan -> filter -> select -> backup -> shutdown', () async {
    final base = Uri.parse('http://127.0.0.1:${server.port}');

    final noTok = await _get(base.replace(path: '/'));
    expect(noTok.statusCode, HttpStatus.forbidden);
    await noTok.drain<void>();

    final idx = await _get(server.launchUri);
    expect(idx.statusCode, HttpStatus.ok);
    await idx.drain<void>();

    // Start scan.
    final scanRes = await _post(
      base.replace(path: '/api/scan'),
      token: server.token,
      body: {'sourcePath': src.path},
    );
    expect(scanRes.statusCode, HttpStatus.accepted);
    await scanRes.drain<void>();

    Map<String, dynamic> state = {};
    for (var i = 0; i < 40; i++) {
      state = await _readJson(await _get(base.replace(path: '/api/state'), token: server.token));
      if (state['scanRunning'] == false && state['hasScan'] == true) break;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(state['totalFiles'], 5);
    // Images, Videos, Documents, Contacts pre-selected (4 files); Audio unchecked.
    expect(state['selectedCount'], 4);
    expect((state['devices'] as List), hasLength(1));

    // Deselect videos category.
    final selRes = await _post(
      base.replace(path: '/api/selection'),
      token: server.token,
      body: {'action': 'category', 'category': 'videos', 'selected': false},
    );
    expect(selRes.statusCode, HttpStatus.ok);
    expect((await _readJson(selRes))['selectedCount'], 3);

    // Check paginated files for images.
    final filesJson = await _readJson(
      await _get(
        base.replace(path: '/api/files', queryParameters: {'category': 'images'}),
        token: server.token,
      ),
    );
    expect(filesJson['total'], 1);

    // Media streaming: rejects missing token and unknown paths.
    final mediaNoTok = await _get(
      base.replace(path: '/api/media', queryParameters: {'path': 'DCIM/a.jpg'}),
    );
    expect(mediaNoTok.statusCode, HttpStatus.forbidden);
    await mediaNoTok.drain<void>();

    final mediaBadPath = await _get(
      base.replace(
        path: '/api/media',
        queryParameters: {'token': server.token, 'path': '../secret.txt'},
      ),
    );
    expect(mediaBadPath.statusCode, HttpStatus.notFound);
    await mediaBadPath.drain<void>();

    // Media streaming: serves image with MIME type & nosniff.
    final mediaOk = await _get(
      base.replace(
        path: '/api/media',
        queryParameters: {'token': server.token, 'path': 'DCIM/a.jpg'},
      ),
    );
    expect(mediaOk.statusCode, HttpStatus.ok);
    expect(mediaOk.headers.contentType?.mimeType, 'image/jpeg');
    expect(mediaOk.headers.value('x-content-type-options'), 'nosniff');
    expect(await utf8.decoder.bind(mediaOk).join(), 'img');

    // Media streaming: supports HTTP Range requests for video seeking.
    final rangeClient = HttpClient();
    final rangeReq = await rangeClient.getUrl(
      base.replace(
        path: '/api/media',
        queryParameters: {'token': server.token, 'path': 'Movies/b.mp4'},
      ),
    );
    rangeReq.headers.set(HttpHeaders.rangeHeader, 'bytes=0-1');
    final rangeRes = await rangeReq.close();
    expect(rangeRes.statusCode, HttpStatus.partialContent);
    expect(rangeRes.headers.value('content-range'), 'bytes 0-1/3');
    expect(await utf8.decoder.bind(rangeRes).join(), 'vi');

    // HEAD /api/media returns headers with empty body.
    final headReq = await rangeClient.headUrl(
      base.replace(
        path: '/api/media',
        queryParameters: {'token': server.token, 'path': 'Movies/b.mp4'},
      ),
    );
    final headRes = await headReq.close();
    expect(headRes.statusCode, HttpStatus.ok);
    expect(headRes.contentLength, 3);
    expect(await headRes.toList(), isEmpty);
    rangeClient.close();

    // open-external rejects unknown paths.
    final extBad = await _post(
      base.replace(path: '/api/open-external'),
      token: server.token,
      body: {'path': '../outside.mp4'},
    );
    expect(extBad.statusCode, HttpStatus.notFound);
    await extBad.drain<void>();

    // Start backup of the 3 selected files (image + document + contacts).
    final bkRes = await _post(
      base.replace(path: '/api/backup'),
      token: server.token,
      body: {
        'destination': dst.path,
        'layout': 'preserve',
        'verifyAfterCopy': true,
      },
    );
    expect(bkRes.statusCode, HttpStatus.accepted);
    await bkRes.drain<void>();

    for (var i = 0; i < 40; i++) {
      state = await _readJson(await _get(base.replace(path: '/api/state'), token: server.token));
      if (state['backupRunning'] == false && state['backupResult'] != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }

    final result = state['backupResult'] as Map<String, dynamic>;
    expect(result['isOk'], isTrue);
    expect(result['copied'], 3);
    expect(await File('${dst.path}/DCIM/a.jpg').exists(), isTrue);
    expect(await File('${dst.path}/Download/c.pdf').exists(), isTrue);
    expect(await File('${dst.path}/Download/contacts.vcf').exists(), isTrue);
    expect(await File('${dst.path}/Movies/b.mp4').exists(), isFalse);
    expect(await File('${dst.path}/manifest.json').exists(), isTrue);

    final quitRes = await _post(base.replace(path: '/api/shutdown'), token: server.token);
    expect(quitRes.statusCode, HttpStatus.ok);
    await quitRes.drain<void>();
    await server.done.timeout(const Duration(seconds: 2));
  });

  test('caches multiple connected devices independently and prunes on disconnect', () async {
    final secondMount = Directory('${gvfs.path}/mtp:host=Android_Galaxy_5678')
      ..createSync(recursive: true);
    final secondSrc = Directory('${secondMount.path}/Internal storage')
      ..createSync(recursive: true);
    await (File('${secondSrc.path}/DCIM/galaxy.jpg')..createSync(recursive: true))
        .writeAsString('galaxy');

    final base = Uri.parse('http://127.0.0.1:${server.port}');
    await _post(base.replace(path: '/api/devices/refresh'), token: server.token);

    // Scan device 1 (Pixel).
    await _post(
      base.replace(path: '/api/scan'),
      token: server.token,
      body: {'sourcePath': src.path},
    );
    Map<String, dynamic> state = {};
    for (var i = 0; i < 40; i++) {
      state = await _readJson(await _get(base.replace(path: '/api/state'), token: server.token));
      if (state['scanRunning'] == false && state['hasScan'] == true) break;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(state['totalFiles'], 5);
    expect(state['selectedCount'], 4);

    // Switch to unscanned device 2 (Galaxy) -> must not show Pixel's files.
    final switchTo2 = await _readJson(
      await _post(
        base.replace(path: '/api/source/activate'),
        token: server.token,
        body: {'sourcePath': secondSrc.path},
      ),
    );
    expect(switchTo2['hasScan'], isFalse);
    expect(switchTo2['totalFiles'], 0);

    // Scan device 2 (Galaxy).
    await _post(
      base.replace(path: '/api/scan'),
      token: server.token,
      body: {'sourcePath': secondSrc.path},
    );
    for (var i = 0; i < 40; i++) {
      state = await _readJson(await _get(base.replace(path: '/api/state'), token: server.token));
      if (state['scanRunning'] == false && state['hasScan'] == true) break;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(state['totalFiles'], 1);
    expect((state['scannedSources'] as Map).length, 2);

    // Switch back to device 1 (Pixel) -> data & selection preserved without rescan!
    final backTo1 = await _readJson(
      await _post(
        base.replace(path: '/api/source/activate'),
        token: server.token,
        body: {'sourcePath': src.path},
      ),
    );
    expect(backTo1['hasScan'], isTrue);
    expect(backTo1['totalFiles'], 5);
    expect(backTo1['selectedCount'], 4);

    // Disconnect device 2 and refresh -> only device 2's cache is pruned.
    await secondMount.delete(recursive: true);
    await _post(base.replace(path: '/api/devices/refresh'), token: server.token);
    state = await _readJson(await _get(base.replace(path: '/api/state'), token: server.token));
    final cachedKeys = (state['scannedSources'] as Map).keys.toList();
    expect(cachedKeys, [src.path]);

    // Disconnect device 1 via /api/devices/disconnect -> clears its cache cleanly.
    final discRes = await _post(
      base.replace(path: '/api/devices/disconnect'),
      token: server.token,
      body: {'deviceId': 'mtp:host=Android_Pixel_1234', 'rootPath': src.parent.path},
    );
    expect(discRes.statusCode, HttpStatus.ok);
    final discJson = await _readJson(discRes);
    expect(discJson['disconnected'], isTrue);
    expect(discJson['clearedSessions'], 1);
    expect((discJson['state']['scannedSources'] as Map), isEmpty);
  });

  test('supports video formats mkv/webm plus sort and format/selection filters', () async {
    await (File('${src.path}/Movies/big.mkv')..createSync(recursive: true))
        .writeAsBytes(List.filled(50, 1));
    await (File('${src.path}/Movies/mid.webm')..createSync(recursive: true))
        .writeAsBytes(List.filled(20, 2));

    final base = Uri.parse('http://127.0.0.1:${server.port}');
    await _post(
      base.replace(path: '/api/scan'),
      token: server.token,
      body: {'sourcePath': src.path},
    );
    Map<String, dynamic> state = {};
    for (var i = 0; i < 40; i++) {
      state = await _readJson(await _get(base.replace(path: '/api/state'), token: server.token));
      if (state['scanRunning'] == false && state['hasScan'] == true) break;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }

    // All 3 video formats (mp4, mkv, webm) must be found under videos.
    final sorted = await _readJson(
      await _get(
        base.replace(
          path: '/api/files',
          queryParameters: {'category': 'videos', 'sort': 'size_desc'},
        ),
        token: server.token,
      ),
    );
    final names = [for (final f in sorted['files'] as List) f['name']];
    expect(names, ['big.mkv', 'mid.webm', 'b.mp4']);
    final exts = [for (final e in sorted['extensions'] as List) e['ext']];
    expect(exts, containsAll(['mp4', 'mkv', 'webm']));

    // Format filter works.
    final onlyWebm = await _readJson(
      await _get(
        base.replace(
          path: '/api/files',
          queryParameters: {'category': 'videos', 'ext': 'webm'},
        ),
        token: server.token,
      ),
    );
    expect([for (final f in onlyWebm['files'] as List) f['name']], ['mid.webm']);

    // Selection filter works.
    await _post(
      base.replace(path: '/api/selection'),
      token: server.token,
      body: {'action': 'files', 'paths': ['Movies/big.mkv'], 'selected': false},
    );
    final unselected = await _readJson(
      await _get(
        base.replace(
          path: '/api/files',
          queryParameters: {'category': 'videos', 'selected': 'no'},
        ),
        token: server.token,
      ),
    );
    expect([for (final f in unselected['files'] as List) f['name']], ['big.mkv']);
  });
}
