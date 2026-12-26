import 'dart:convert';

import 'package:desktop_backup/categories.dart';
import 'package:desktop_backup/scanner.dart';
import 'package:desktop_backup/source_fs.dart';
import 'package:test/test.dart';

void main() {
  test('parses Windows MTP URI cleanly', () {
    final parsed = WindowsMtpBackend.parseUri(r'mtp://YWJj|\Internal storage\DCIM\a.jpg');
    expect(parsed, isNotNull);
    expect(parsed!.deviceKey, 'YWJj');
    expect(parsed.remotePath, r'\Internal storage\DCIM\a.jpg');
    expect(WindowsMtpBackend.parseUri('/local/path'), isNull);
    expect(WindowsMtpBackend.parseUri('mtp://missing-sep'), isNull);
  });

  test('detects devices, scans, and streams byte ranges via MTP backend', () async {
    final recordedStreamArgs = <List<String>>[];
    final backend = WindowsMtpBackend(
      helperPath: 'mtp_helper.exe',
      jsonRunner: (args) async {
        if (args.first == 'devices') {
          return jsonEncode([
            {
              'id': 'dev1',
              'name': 'Pixel 8',
              'storageRoots': ['Internal storage'],
            },
          ]);
        }
        if (args.first == 'list') {
          final remote = args[4];
          if (remote == r'\Internal storage') {
            return jsonEncode([
              {'name': 'DCIM', 'path': r'\Internal storage\DCIM', 'isDir': true, 'size': 0, 'modifiedMs': 0},
              {'name': '.hidden', 'path': r'\Internal storage\.hidden', 'isDir': true, 'size': 0, 'modifiedMs': 0},
            ]);
          }
          if (remote == r'\Internal storage\DCIM') {
            return jsonEncode([
              {'name': 'photo.jpg', 'path': r'\Internal storage\DCIM\photo.jpg', 'isDir': false, 'size': 5, 'modifiedMs': 1700000000000},
            ]);
          }
        }
        if (args.first == 'stat') {
          return jsonEncode({'size': 5, 'modifiedMs': 1700000000000});
        }
        throw StateError('Unexpected args: $args');
      },
      streamRunner: (args) {
        recordedStreamArgs.add(args);
        return Stream.value(utf8.encode('el'));
      },
    );

    final scanner = DeviceScanner(backend: backend);
    final devices = await scanner.detectDevices();
    expect(devices, hasLength(1));
    expect(devices.first.name, 'Pixel 8');
    expect(devices.first.rootPath, r'mtp://dev1|\');

    final summary = await scanner.scan(r'mtp://dev1|\Internal storage');
    expect(summary.unreadable, isEmpty);
    expect(summary.files, hasLength(1));
    expect(summary.files.first.relativePath, 'DCIM/photo.jpg');
    expect(summary.files.first.category, FileCategory.images);

    expect(await backend.statSize(summary.files.first.fullPath), 5);

    final bytes = await backend.openRead(summary.files.first.fullPath, 1, 3).expand((c) => c).toList();
    expect(utf8.decode(bytes), 'el');
    expect(
      recordedStreamArgs.single,
      ['stream', '--device', 'dev1', '--path', r'\Internal storage\DCIM\photo.jpg', '--start', '1', '--end', '3'],
    );
  });
}
