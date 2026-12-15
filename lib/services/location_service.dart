import 'dart:developer';

import 'package:geolocator/geolocator.dart';

const LocationSettings coarseLocation = LocationSettings(
  accuracy: LocationAccuracy.low,
  timeLimit: Duration(seconds: 30),
);

bool canLocate(LocationPermission permission) =>
    permission == LocationPermission.whileInUse
    || permission == LocationPermission.always;

Future<LocationPermission> requestForegroundLocation() async {
  final permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    return Geolocator.requestPermission();
  }
  return permission;
}

Future<Position?> currentPosition() async {
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: coarseLocation);
  } catch (e) {
    log(e.toString());
  }
  try {
    return await Geolocator.getLastKnownPosition();
  } catch (e) {
    log(e.toString());
    return null;
  }
}

Future<void> openLocationSettings() async {
  if (await Geolocator.isLocationServiceEnabled()) {
    await Geolocator.openAppSettings();
  } else {
    await Geolocator.openLocationSettings();
  }
}
