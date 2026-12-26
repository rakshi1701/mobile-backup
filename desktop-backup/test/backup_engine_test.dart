import 'dart:convert';
import 'dart:io';

import 'package:core/manifest.dart';
import 'package:desktop_backup/backup_engine.dart';
import 'package:desktop_backup/scanner.dart';
import 'package:test/test.dart';

void main() {
  late Directory src;
  late Directory dst;

  setUp(() async {
    src = await Directory.systemTemp.createTemp('db_src_');
    dst = await Directory.systemTemp.createTemp('db_dst_');
  });

  tearDown(() async {
    if (await src.exists()) await src.delete(recursive: true);
    if (await dst.exists()) await dst.delete(recursive: true);
  });

  test('copies, verifies, writes core manifest v1, and skips identical on re-run', () async {
    await (File('${src.path}/DCIM/a.jpg')..createSync(recursive: true)).writeAsString('photo-data');
    await (File('${src.path}/Download/b.pdf')..createSync(recursive: true)).writeAsString('pdf-data');

    final summary = await const DeviceScanner().scan(src.path);
    final first = await runBackup(
      files: summary.files,
      destination: dst.path,
      freeSpaceChecker: (_) async => 10 * 1024 * 1024,
    );

    expect(first.isOk, isTrue);
    expect(first.copied, 2);
    expect(first.skippedAlreadyBackedUp, 0);
    expect(first.manifestWritten, isTrue);

    final manifest = Manifest.fromJson(
      jsonDecode(await File('${dst.path}/manifest.json').readAsString()) as Map<String, dynamic>,
    );
    expect(manifest.entries, hasLength(2));

    // Re-running skips already-identical files cleanly.
    final second = await runBackup(
      files: summary.files,
      destination: dst.path,
      freeSpaceChecker: (_) async => 10 * 1024 * 1024,
    );
    expect(second.isOk, isTrue);
    expect(second.copied, 0);
    expect(second.skippedAlreadyBackedUp, 2);
  });

  test('supports category layout without overwriting conflicting files', () async {
    await (File('${src.path}/DCIM/a.jpg')..createSync(recursive: true)).writeAsString('new-photo');
    await (File('${dst.path}/Images/DCIM/a.jpg')..createSync(recursive: true)).writeAsString('old-different');

    final summary = await const DeviceScanner().scan(src.path);
    final result = await runBackup(
      files: summary.files,
      destination: dst.path,
      layout: BackupLayout.byCategory,
      freeSpaceChecker: (_) async => 10 * 1024 * 1024,
    );

    expect(result.isOk, isFalse);
    expect(result.conflicts, hasLength(1));
    expect(await File('${dst.path}/Images/DCIM/a.jpg').readAsString(), 'old-different');
  });

  test('fails fast when destination lacks free space', () async {
    await (File('${src.path}/a.jpg')..createSync(recursive: true)).writeAsString('1234567890');
    final summary = await const DeviceScanner().scan(src.path);
    final result = await runBackup(
      files: summary.files,
      destination: dst.path,
      freeSpaceChecker: (_) async => 5,
    );

    expect(result.isOk, isFalse);
    expect(result.fatalError, contains('Not enough free space'));
    expect(await File('${dst.path}/a.jpg').exists(), isFalse);
  });
}
