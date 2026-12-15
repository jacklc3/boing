import 'package:boing/data/muted_places.dart';
import 'package:boing/services/position_reporter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final position =
    ReportedPosition(51.75, -1.26, 'Oxford, UK', DateTime.utc(2026));

  test('mutedPlace stores the rounded position, radius, label and area', () {
    expect(mutedPlace(position, 10, ' Home '), {'lat': 51.75, 'lng': -1.26,
      'radius': 10, 'label': 'Home', 'area': 'Oxford'});
  });

  test('mutedPlace leaves out an empty label', () {
    expect(mutedPlace(position, 5, '  '),
      {'lat': 51.75, 'lng': -1.26, 'radius': 5, 'area': 'Oxford'});
  });

  test('placeDetails shows the area when it is known', () {
    expect(placeDetails({'radius': 10, 'area': 'Oxford'}), 'Oxford · 10 km');
    expect(placeDetails({'radius': 5}), '5 km');
  });

  test('offers radii the rules accept', () {
    expect(mutedRadiiKm.every((km) => km > 0 && km <= 50), isTrue);
    expect(maxMutedPlaces, 5);
  });

  test('readMutedPlaces tolerates missing or malformed data', () {
    expect(readMutedPlaces(null), isEmpty);
    expect(readMutedPlaces({'mutedPlaces': 'home'}), isEmpty);
    expect(readMutedPlaces({
      'mutedPlaces': [
        {'lat': 51.75, 'lng': -1.26, 'radius': 10},
        'bad',
      ],
    }), [{'lat': 51.75, 'lng': -1.26, 'radius': 10}]);
  });
}
