import 'dart:convert';

import 'package:core/manifest.dart';
import 'package:test/test.dart';

void main() {
  final entry = ManifestEntry(
    path: 'DCIM/Camera/a.jpg',
    size: 3,
    modifiedMs: 1700000000000,
    sha256: 'a' * 64,
  );

  test('round trips through JSON', () {
    final m = Manifest([entry]);
    final back = Manifest.fromJson(jsonDecode(jsonEncode(m)));
    expect(back.toJson(), m.toJson());
  });

  test('rejects damaged data', () {
    for (final bad in [
      <String, dynamic>{},
      {'version': 2, 'entries': []},
      {'version': 1, 'entries': [null]},
      {'version': 1, 'entries': [{...entry.toJson(), 'sha256': 'abc'}]},
      {'version': 1, 'entries': [{...entry.toJson()}..remove('size')]},
    ]) {
      expect(() => Manifest.fromJson(bad), throwsFormatException);
    }
  });
}
