import 'package:boing/data/profiles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads trimmed text fields and ignores the rest', () {
    final profile = Profile.fromData('u1', {
      'name': ' Priya ',
      'status': 'Free for coffee',
      'from': 'Mumbai',
      'based': 42,
    });
    expect(profile.uid, 'u1');
    expect(profile.name, 'Priya');
    expect(profile.status, 'Free for coffee');
    expect(profile.from, 'Mumbai');
    expect(profile.based, '');
  });

  test('treats a missing document as empty', () {
    final profile = Profile.fromData('u2', null);
    expect(profile.name, '');
    expect(profile.status, '');
  });

  test('sorts by name, case blind, then uid', () {
    final sorted = byName([
      const Profile('c', name: 'sam'),
      const Profile('b', name: 'Ada'),
      const Profile('a', name: 'Sam'),
    ]);
    expect([for (final p in sorted) p.uid], ['b', 'a', 'c']);
  });
}
