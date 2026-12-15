import 'package:boing/nearby.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 14, 12);
  Timestamp hoursAgo(int hours) =>
      Timestamp.fromDate(now.subtract(Duration(hours: hours)));

  test('returns nobody for missing data', () {
    expect(parseNearby(null), isEmpty);
    expect(parseNearby({}), isEmpty);
    expect(parseNearby({'friends': 'nope'}), isEmpty);
  });

  test('lists friends sorted by uid', () {
    final nearby = parseNearby({
      'friends': {
        'zed': {'since': hoursAgo(3)},
        'amy': {'since': hoursAgo(2)},
      },
    });
    expect([for (final friend in nearby) friend.uid], ['amy', 'zed']);
    expect(nearby.first.since, hoursAgo(2).toDate());
  });

  test('drops malformed entries', () {
    final nearby = parseNearby({
      'friends': {
        'noSince': <String, dynamic>{},
        'notAMap': 'Oxford, UK',
        'listed': {'since': hoursAgo(1)},
      },
    });
    expect([for (final friend in nearby) friend.uid], ['listed']);
  });

  test('shows the time for today and the date before', () {
    expect(togetherSince(DateTime(2026, 12, 14, 9, 5), now),
      'Together since 09:05');
    expect(togetherSince(DateTime(2026, 12, 13, 23, 30), now),
      'Together since Dec 13');
  });
}
