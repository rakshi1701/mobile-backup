import 'dart:convert';
import 'dart:io';

import 'package:core/manifest.dart';
import 'package:crypto/crypto.dart';
import 'package:receiver/web_ui.dart';
import 'package:test/test.dart';

String _sha(List<int> bytes) => sha256.convert(bytes).toString();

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
  final raw = await utf8.decoder.bind(res).join();
  return jsonDecode(raw) as Map<String, dynamic>;
}

void main() {
  late Directory temp;
  late WebUiServer server;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('phonebackup_webui_');
    server = WebUiServer(
      token: 'testtoken123',
      pickFolder: () async => temp.path,
    );
    await server.start();
  });

  tearDown(() async {
    await server.stop();
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('requires token on index and API routes', () async {
    final base = Uri.parse('http://127.0.0.1:${server.port}');

    final badIndex = await _get(base.replace(path: '/'));
    expect(badIndex.statusCode, HttpStatus.forbidden);
    await badIndex.drain<void>();

    final goodIndex = await _get(server.launchUri);
    expect(goodIndex.statusCode, HttpStatus.ok);
    expect(goodIndex.headers.value('cache-control'), 'no-store');
    final html = await utf8.decoder.bind(goodIndex).join();
    expect(html, contains('Phone Backup'));

    final badApi = await _get(base.replace(path: '/api/state'));
    expect(badApi.statusCode, HttpStatus.forbidden);
    await badApi.drain<void>();
  });

  test('pick-folder returns picked path', () async {
    final base = Uri.parse('http://127.0.0.1:${server.port}/api/pick-folder');
    final res = await _post(base, token: server.token);
    expect(res.statusCode, HttpStatus.ok);
    final data = await _readJson(res);
    expect(data['path'], temp.path);
  });

  test('verifies a valid backup folder via API', () async {
    final data = utf8.encode('hello ui');
    await File('${temp.path}/a.txt').writeAsBytes(data);
    await File('${temp.path}/manifest.json').writeAsString(
      jsonEncode(
        Manifest([
          ManifestEntry(
            path: 'a.txt',
            size: data.length,
            modifiedMs: 1700000000000,
            sha256: _sha(data),
          ),
        ]),
      ),
    );

    final verifyUri = Uri.parse('http://127.0.0.1:${server.port}/api/verify');
    final startRes = await _post(
      verifyUri,
      token: server.token,
      body: {'dir': temp.path},
    );
    expect(startRes.statusCode, HttpStatus.accepted);
    await startRes.drain<void>();

    final stateUri = Uri.parse('http://127.0.0.1:${server.port}/api/state');
    Map<String, dynamic> state = {};
    for (var i = 0; i < 40; i++) {
      final res = await _get(stateUri, token: server.token);
      state = await _readJson(res);
      if (state['running'] == false && state['result'] != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }

    expect(state['running'], isFalse);
    final result = state['result'] as Map<String, dynamic>;
    expect(result['isOk'], isTrue);
    expect(result['verifiedEntries'], 1);
  });

  test('rejects missing dir on verify', () async {
    final verifyUri = Uri.parse('http://127.0.0.1:${server.port}/api/verify');
    final res = await _post(verifyUri, token: server.token, body: {});
    expect(res.statusCode, HttpStatus.badRequest);
    await res.drain<void>();
  });

  test('shutdown endpoint stops the server', () async {
    final shutdownUri = Uri.parse('http://127.0.0.1:${server.port}/api/shutdown');
    final res = await _post(shutdownUri, token: server.token);
    expect(res.statusCode, HttpStatus.ok);
    await res.drain<void>();
    await server.done.timeout(const Duration(seconds: 2));
  });
}
