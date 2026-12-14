import 'package:boing/nearby.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 14, 12);
  Timestamp hoursAgo(int hours) =>
      Timestamp.fromDate(now.subtract(Duration(hours: hours)));

  test('returns nobody for missing data', () {
    expect(parseNearby(null, now), isEmpty);
    expect(parseNearby({}, now), isEmpty);
    expect(parseNearby({'friends': 'nope'}, now), isEmpty);
  });

  test('lists fresh friends sorted by uid', () {
    final nearby = parseNearby({
      'friends': {
        'zed': {
          'location': 'Oxford, UK',
          'since': hoursAgo(3),
          'time': hoursAgo(1),
        },
        'amy': {
          'location': 'Abingdon, UK',
          'since': hoursAgo(2),
          'time': hoursAgo(0),
        },
      },
    }, now);
    expect([for (final friend in nearby) friend.uid], ['amy', 'zed']);
    expect(nearby.first.location, 'Abingdon, UK');
    expect(nearby.first.since, hoursAgo(2).toDate());
  });

  test('drops stale and malformed entries', () {
    final nearby = parseNearby({
      'friends': {
        'stale': {
          'location': 'Oxford, UK',
          'since': hoursAgo(30),
          'time': hoursAgo(25),
        },
        'noLocation': {'since': hoursAgo(1), 'time': hoursAgo(1)},
        'notAMap': 'Oxford, UK',
        'fresh': {
          'location': 'Oxford, UK',
          'since': hoursAgo(1),
          'time': hoursAgo(1),
        },
      },
    }, now);
    expect([for (final friend in nearby) friend.uid], ['fresh']);
  });
}
