import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';

import 'geo.dart';

class ReportedPosition {
  final double lat;
  final double lng;
  final String label;
  final DateTime time;

  const ReportedPosition(this.lat, this.lng, this.label, this.time);
}

const Duration refreshAfter = Duration(hours: 1);

bool shouldReport(ReportedPosition? last, double lat, double lng,
    DateTime now) {
  return last == null
      || last.lat != roundCoordinate(lat)
      || last.lng != roundCoordinate(lng)
      || now.difference(last.time) >= refreshAfter;
}

class PositionReporter {
  final FirebaseFirestore firestore;
  final Geocoding geocoding;
  ReportedPosition? last;

  PositionReporter({FirebaseFirestore? firestore, Geocoding? geocoding})
      : firestore = firestore ?? FirebaseFirestore.instance,
        geocoding = geocoding ?? Geocoding(locale: const Locale("en"));

  bool needsReport(double lat, double lng, DateTime now) =>
      shouldReport(last, lat, lng, now);

  Future<ReportedPosition?> report(String uid, double lat, double lng) async {
    final roundedLat = roundCoordinate(lat);
    final roundedLng = roundCoordinate(lng);
    final placemarks =
        await geocoding.placemarkFromCoordinates(roundedLat, roundedLng);
    final label = placemarks.isEmpty ? null : placeLabel(placemarks.first);
    if (label == null) {
      return null;
    }
    await firestore.collection("positions").doc(uid).set({
      "lat": roundedLat,
      "lng": roundedLng,
      "label": label,
      "time": FieldValue.serverTimestamp(),
    });
    return last =
        ReportedPosition(roundedLat, roundedLng, label, DateTime.now());
  }
}
