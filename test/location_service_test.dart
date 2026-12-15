import 'package:boing/services/location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  test('canLocate accepts foreground and background permission', () {
    expect(canLocate(LocationPermission.whileInUse), isTrue);
    expect(canLocate(LocationPermission.always), isTrue);
    expect(canLocate(LocationPermission.denied), isFalse);
    expect(canLocate(LocationPermission.deniedForever), isFalse);
    expect(canLocate(LocationPermission.unableToDetermine), isFalse);
  });

  test('asks for a coarse fix with a time limit', () {
    expect(coarseLocation.accuracy, LocationAccuracy.low);
    expect(coarseLocation.timeLimit, isNotNull);
  });
}
