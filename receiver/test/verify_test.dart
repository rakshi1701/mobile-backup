import 'dart:convert';
import 'dart:io';

import 'package:core/manifest.dart';
import 'package:crypto/crypto.dart';
import 'package:receiver/verify.dart';
import 'package:test/test.dart';

String _sha(List<int> bytes) => sha256.convert(bytes).toString();

Future<void> _writeManifest(Directory dir, List<ManifestEntry> entries) async {
  final manifest = Manifest(entries);
  await File('${dir.path}/manifest.json').writeAsString(jsonEncode(manifest));
}

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('phonebackup_verify_');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('passes for valid manifest and matching files', () async {
    final data = utf8.encode('hello photo');
    final file = File('${temp.path}/DCIM/Camera/a.jpg')..createSync(recursive: true);
    await file.writeAsBytes(data);

    await _writeManifest(temp, [
      ManifestEntry(
        path: 'DCIM/Camera/a.jpg',
        size: data.length,
        modifiedMs: 1700000000000,
        sha256: _sha(data),
      ),
    ]);

    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isTrue);
    expect(result.verifiedEntries, 1);
    expect(result.extraFiles, isEmpty);
  });

  test('fails on missing file', () async {
    await _writeManifest(temp, [
      ManifestEntry(
        path: 'DCIM/missing.jpg',
        size: 3,
        modifiedMs: 1700000000000,
        sha256: _sha([1, 2, 3]),
      ),
    ]);

    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isFalse);
    expect(result.missing, ['DCIM/missing.jpg']);
  });

  test('fails on size mismatch and hash mismatch', () async {
    final a = utf8.encode('abc');
    final b = utf8.encode('xyz');
    await File('${temp.path}/a.bin').writeAsBytes(a);
    await File('${temp.path}/b.bin').writeAsBytes(b);

    await _writeManifest(temp, [
      ManifestEntry(
        path: 'a.bin',
        size: 4,
        modifiedMs: 1700000000000,
        sha256: _sha(a),
      ),
      ManifestEntry(
        path: 'b.bin',
        size: b.length,
        modifiedMs: 1700000000000,
        sha256: _sha(a),
      ),
    ]);

    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isFalse);
    expect(result.sizeMismatches, hasLength(1));
    expect(result.hashMismatches, hasLength(1));
  });

  test('rejects damaged manifest.json', () async {
    await File('${temp.path}/manifest.json').writeAsString('{"version": 1}');
    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isFalse);
    expect(result.fatalError, contains('Invalid manifest.json'));
  });

  test('rejects missing manifest.json', () async {
    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isFalse);
    expect(result.fatalError, contains('manifest.json not found'));
  });

  test('rejects path traversal and duplicate entries', () async {
    final data = utf8.encode('ok');
    await File('${temp.path}/ok.txt').writeAsBytes(data);
    await _writeManifest(temp, [
      ManifestEntry(
        path: '../outside.txt',
        size: 1,
        modifiedMs: 0,
        sha256: _sha([0]),
      ),
      ManifestEntry(
        path: 'ok.txt',
        size: data.length,
        modifiedMs: 0,
        sha256: _sha(data),
      ),
      ManifestEntry(
        path: 'ok.txt',
        size: data.length,
        modifiedMs: 0,
        sha256: _sha(data),
      ),
    ]);

    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isFalse);
    expect(result.badEntries, hasLength(2));
    expect(result.verifiedEntries, 1);
  });

  test('reports extra files not listed in manifest', () async {
    final data = utf8.encode('ok');
    await File('${temp.path}/ok.txt').writeAsBytes(data);
    await File('${temp.path}/extra.txt').writeAsBytes(utf8.encode('extra'));
    await _writeManifest(temp, [
      ManifestEntry(
        path: 'ok.txt',
        size: data.length,
        modifiedMs: 0,
        sha256: _sha(data),
      ),
    ]);

    final result = await verifyBackupDir(temp.path);
    expect(result.isOk, isTrue);
    expect(result.extraFiles, ['extra.txt']);
  });
}
