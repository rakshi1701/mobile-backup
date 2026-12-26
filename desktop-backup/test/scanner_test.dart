import 'dart:io';

import 'package:desktop_backup/categories.dart';
import 'package:desktop_backup/scanner.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('db_scan_');
  });

  tearDown(() async {
    if (await temp.exists()) {
      await temp.delete(recursive: true);
    }
  });

  test('detects MTP devices and storage roots', () async {
    final mount = Directory('${temp.path}/mtp:host=Android_Android_db2d971d/Internal storage')
      ..createSync(recursive: true);
    expect(await mount.exists(), isTrue);

    final scanner = DeviceScanner(gvfsDirOverride: temp.path);
    final devices = await scanner.detectDevices();
    expect(devices, hasLength(1));
    expect(devices.first.name, 'Android (db2d971d)');
    expect(devices.first.storageRoots, ['Internal storage']);
    expect(devices.first.isMtp, isTrue);
  });

  test('scans, categorizes, skips hidden & Android/data by default', () async {
    final files = {
      'DCIM/Camera/a.jpg': 'img',
      'Movies/b.mp4': 'vid',
      'Download/c.pdf': 'doc',
      'Download/contacts.vcf': 'BEGIN:VCARD\nEND:VCARD',
      'Music/d.mp3': 'aud',
      'misc.bin': 'oth',
      '.secret/hide.jpg': 'hidden',
      'Android/data/com.app/cache.jpg': 'sys',
      'Android/media/WhatsApp/photo.png': 'wa',
    };
    for (final entry in files.entries) {
      final f = File('${temp.path}/${entry.key}')..createSync(recursive: true);
      await f.writeAsString(entry.value);
    }

    final scanner = DeviceScanner(gvfsDirOverride: temp.path);
    final summary = await scanner.scan(temp.path);

    expect(summary.cancelled, isFalse);
    expect(summary.unreadable, isEmpty);
    final byPath = {for (final f in summary.files) f.relativePath: f.category};
    expect(byPath['DCIM/Camera/a.jpg'], FileCategory.images);
    expect(byPath['Android/media/WhatsApp/photo.png'], FileCategory.images);
    expect(byPath['Movies/b.mp4'], FileCategory.videos);
    expect(byPath['Download/c.pdf'], FileCategory.documents);
    expect(byPath['Download/contacts.vcf'], FileCategory.contacts);
    expect(byPath['Music/d.mp3'], FileCategory.audio);
    expect(byPath['misc.bin'], FileCategory.other);
    expect(byPath.containsKey('.secret/hide.jpg'), isFalse);
    expect(byPath.containsKey('Android/data/com.app/cache.jpg'), isFalse);

    final withHidden = await scanner.scan(temp.path, includeHidden: true);
    expect(withHidden.files.any((f) => f.relativePath == '.secret/hide.jpg'), isTrue);
  });
}
