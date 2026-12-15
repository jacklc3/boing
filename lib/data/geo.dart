import 'package:geocoding/geocoding.dart';

double roundCoordinate(double value) {
  const scale = 100;
  return (value * scale).round() / scale;
}

String? placeLabel(Placemark placemark) {
  final country = placemark.country;
  if (country == null || country.isEmpty) {
    return null;
  }
  for (final place in [placemark.locality, placemark.subAdministrativeArea,
      placemark.administrativeArea]) {
    if (place != null && place.isNotEmpty) {
      return "$place, $country";
    }
  }
  return country;
}

String cityOf(String label) => label.split(", ").first;
