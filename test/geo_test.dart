import 'package:boing/geo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';

void main() {
  group('roundCoordinate', () {
    test('rounds to two decimal places', () {
      expect(roundCoordinate(51.75489), 51.75);
      expect(roundCoordinate(51.755001), 51.76);
      expect(roundCoordinate(-1.25777), -1.26);
      expect(roundCoordinate(0.004), 0);
      expect(roundCoordinate(-180), -180);
    });

    test('matches the decimal the rules expect', () {
      for (final value in [48.8566, 2.3522, -33.8688, 151.2093, 0.125]) {
        final rounded = roundCoordinate(value);
        expect((rounded * 100).round() / 100, rounded);
      }
    });
  });

  group('placeLabel', () {
    test('prefers the locality', () {
      expect(placeLabel(Placemark(
        locality: 'Oxford',
        subAdministrativeArea: 'Oxfordshire',
        country: 'United Kingdom',
      )), 'Oxford, United Kingdom');
    });

    test('falls back to wider areas, then the country', () {
      expect(placeLabel(Placemark(
        locality: '',
        subAdministrativeArea: 'Oxfordshire',
        country: 'United Kingdom',
      )), 'Oxfordshire, United Kingdom');
      expect(placeLabel(Placemark(
        administrativeArea: 'England',
        country: 'United Kingdom',
      )), 'England, United Kingdom');
      expect(placeLabel(Placemark(country: 'United Kingdom')),
        'United Kingdom');
    });

    test('needs a country', () {
      expect(placeLabel(Placemark(locality: 'Oxford')), isNull);
      expect(placeLabel(Placemark(locality: 'Oxford', country: '')), isNull);
    });
  });

  test('isFresh allows up to 24 hours', () {
    final now = DateTime.utc(2026, 12, 14, 12);
    expect(isFresh(now.subtract(const Duration(hours: 24)), now), isTrue);
    expect(isFresh(now.subtract(const Duration(hours: 24, seconds: 1)), now),
      isFalse);
  });
}
