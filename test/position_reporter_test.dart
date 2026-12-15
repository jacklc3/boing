import 'package:boing/services/position_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 14, 12);
  final last = ReportedPosition(51.75, -1.26, 'Oxford, UK', now);

  test('reports the first position', () {
    expect(shouldReport(null, 51.75, -1.26, now), isTrue);
  });

  test('skips moves within the same rounded cell', () {
    expect(shouldReport(last, 51.7512, -1.2649, now), isFalse);
  });

  test('reports a new rounded cell', () {
    expect(shouldReport(last, 51.7551, -1.26, now), isTrue);
    expect(shouldReport(last, 51.75, -1.2451, now), isTrue);
  });

  test('refreshes an unchanged position after an hour', () {
    expect(shouldReport(last, 51.75, -1.26,
      now.add(const Duration(minutes: 59))), isFalse);
    expect(shouldReport(last, 51.75, -1.26, now.add(refreshAfter)), isTrue);
  });
}
