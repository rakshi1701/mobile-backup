import 'package:desktop_backup/categories.dart';
import 'package:test/test.dart';

void main() {
  test('classifies images, videos, documents, audio, and other', () {
    expect(categorizePath('DCIM/Camera/IMG_001.JPG'), FileCategory.images);
    expect(categorizePath('Pictures/a.heic'), FileCategory.images);
    expect(categorizePath('DCIM/video.mp4'), FileCategory.videos);
    expect(categorizePath('Movies/clip.MKV'), FileCategory.videos);
    expect(categorizePath('Movies/clip.webm'), FileCategory.videos);
    expect(categorizePath('Movies/clip.ogv'), FileCategory.videos);
    expect(categorizePath('Movies/clip.3g2'), FileCategory.videos);
    expect(categorizePath('Movies/clip.mkv '), FileCategory.videos);
    expect(fileExtension('Movies/clip.MKV '), 'mkv');
    expect(categorizePath('Download/report.pdf'), FileCategory.documents);
    expect(categorizePath('notes.docx'), FileCategory.documents);
    expect(categorizePath('data.csv'), FileCategory.documents);
    expect(categorizePath('Download/contacts.vcf'), FileCategory.contacts);
    expect(categorizePath('family.VCARD'), FileCategory.contacts);
    expect(categorizePath('Music/song.mp3'), FileCategory.audio);
    expect(categorizePath('Download/archive.zip'), FileCategory.other);
    expect(categorizePath('Makefile'), FileCategory.other);
    expect(categorizePath('.hidden'), FileCategory.other);
  });
}
