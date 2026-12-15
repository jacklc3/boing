import 'package:boing/services/friend_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('friend links round trip their code', () {
    final link = friendLink('abc 123');
    expect(link.toString(), 'https://boing-fb.web.app/add/abc%20123');
    expect(codeFromLink(link), 'abc 123');
  });

  test('other links carry no code', () {
    for (final link in [
      'https://example.com/add/abc',
      'http://boing-fb.web.app/add/abc',
      'https://boing-fb.web.app/abc',
      'https://boing-fb.web.app/add/',
      'https://boing-fb.web.app/add/abc/more',
    ]) {
      expect(codeFromLink(Uri.parse(link)), isNull, reason: link);
    }
  });

  test('scans accept only friend links', () {
    expect(codeFromScan(' https://boing-fb.web.app/add/abc\n'), 'abc');
    expect(codeFromScan('abc'), isNull);
  });
}
