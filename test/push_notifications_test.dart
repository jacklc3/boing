import 'package:boing/services/push_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('friendOf reads the friend of a together message', () {
    expect(friendOf(const RemoteMessage(
      data: {'type': 'together', 'uid': 'bob'})), 'bob');
  });

  test('friendOf ignores other messages', () {
    expect(friendOf(const RemoteMessage()), isNull);
    expect(friendOf(const RemoteMessage(data: {'type': 'other', 'uid': 'bob'})),
      isNull);
    expect(friendOf(const RemoteMessage(data: {'type': 'together'})), isNull);
    expect(friendOf(const RemoteMessage(
      data: {'type': 'together', 'uid': ''})), isNull);
  });

  group('needsRegistration', () {
    final now = DateTime(2026, 12, 15, 12);

    test('registers a token never registered', () {
      expect(needsRegistration(null, 'token', now), isTrue);
    });

    test('skips a token registered within a day', () {
      final last =
        (token: 'token', time: now.subtract(const Duration(hours: 23)));
      expect(needsRegistration(last, 'token', now), isFalse);
    });

    test('registers again after a day or for a new token', () {
      final last =
        (token: 'token', time: now.subtract(const Duration(days: 1)));
      expect(needsRegistration(last, 'token', now), isTrue);
      final recent = (token: 'old', time: now);
      expect(needsRegistration(recent, 'token', now), isTrue);
    });
  });
}
