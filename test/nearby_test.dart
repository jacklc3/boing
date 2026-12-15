import 'package:boing/data/nearby.dart';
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

  test('reads when each friend came nearby', () {
    final nearby = parseNearby({
      'friends': {'amy': {'since': hoursAgo(2)}},
    });
    expect(nearby.single.uid, 'amy');
    expect(nearby.single.since, hoursAgo(2).toDate());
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

  test('says how long a friend has been nearby', () {
    String label(Duration ago) => nearbyFor(now.subtract(ago), now);
    expect(label(const Duration(seconds: 20)), 'Nearby for 1 minute');
    expect(label(const Duration(minutes: 25)), 'Nearby for 25 minutes');
    expect(label(const Duration(hours: 1, minutes: 59)), 'Nearby for 1 hour');
    expect(label(const Duration(hours: 5)), 'Nearby for 5 hours');
    expect(label(const Duration(days: 3, hours: 2)), 'Nearby for 3 days');
  });
}
