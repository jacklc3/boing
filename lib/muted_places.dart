import 'position_reporter.dart';

const int maxMutedPlaces = 5;
const List<int> mutedRadiiKm = [1, 5, 10, 25, 50];

Map<String, Object> mutedPlace(ReportedPosition position, int radius,
    String label) {
  final trimmed = label.trim();
  return {
    "lat": position.lat,
    "lng": position.lng,
    "radius": radius,
    if (trimmed.isNotEmpty) "label": trimmed,
  };
}

List<Map<String, dynamic>> readMutedPlaces(Map<String, dynamic>? settings) {
  final places = settings?["mutedPlaces"];
  if (places is! List) {
    return [];
  }
  return [
    for (final place in places)
      if (place is Map<String, dynamic>) place,
  ];
}
