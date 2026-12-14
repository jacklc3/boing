import 'package:boing/push_notifications.dart';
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
}
