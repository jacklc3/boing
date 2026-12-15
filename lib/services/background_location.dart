import 'dart:developer';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:workmanager/workmanager.dart';

import '../firebase_options.dart';
import 'location_service.dart';
import 'position_reporter.dart';
import 'significant_location.dart';

const String backgroundTask = "reportPosition";
const Duration backgroundFrequency = Duration(hours: 1);
const MethodChannel backgroundPermission =
  MethodChannel("boing/background_location");

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) => reportInBackground());
}

Future<bool> reportInBackground() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);
    if (await Geolocator.checkPermission() != LocationPermission.always) {
      return true;
    }
    final position = await currentPosition();
    if (position != null) {
      await reportIfSharing(position.latitude, position.longitude);
    }
    return true;
  } catch (e) {
    log(e.toString());
    return false;
  }
}

Future<void> reportIfSharing(double lat, double lng) async {
  final user = await FirebaseAuth.instance.authStateChanges().first;
  if (user == null) {
    return;
  }
  final settings = await FirebaseFirestore.instance
    .collection("settings").doc(user.uid).get();
  if (settings.data()?["paused"] == true) {
    return;
  }
  await PositionReporter().report(user.uid, lat, lng);
}

Future<void> initBackgroundLocation() async {
  if (Platform.isAndroid) {
    await Workmanager().initialize(callbackDispatcher);
  } else if (Platform.isIOS) {
    await SignificantLocation.listen(reportIfSharing);
  }
}

Future<void> requestBackgroundLocation() async {
  if (!Platform.isAndroid) {
    await Geolocator.requestPermission();
  } else if (canLocate(await requestForegroundLocation())) {
    await backgroundPermission.invokeMethod("request");
  }
}

Future<bool> syncBackgroundUpdates() async {
  final enabled =
    await Geolocator.checkPermission() == LocationPermission.always;
  if (Platform.isAndroid) {
    if (enabled) {
      await Workmanager().registerPeriodicTask(
        backgroundTask,
        backgroundTask,
        frequency: backgroundFrequency,
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } else {
      await Workmanager().cancelByUniqueName(backgroundTask);
    }
  } else if (Platform.isIOS) {
    await (enabled ? SignificantLocation.start() : SignificantLocation.stop());
  }
  return enabled;
}
