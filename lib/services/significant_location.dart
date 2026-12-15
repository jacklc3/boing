import 'package:flutter/services.dart';

class SignificantLocation {
  static const MethodChannel channel =
    MethodChannel("boing/significant_location");

  static Future<void> listen(
      Future<void> Function(double lat, double lng) onLocation) async {
    channel.setMethodCallHandler((call) async {
      if (call.method == "location") {
        final arguments = Map<String, dynamic>.from(call.arguments as Map);
        await onLocation(arguments["lat"] as double,
          arguments["lng"] as double);
      }
    });
    await channel.invokeMethod("ready");
  }

  static Future<void> start() => channel.invokeMethod("start");

  static Future<void> stop() => channel.invokeMethod("stop");
}
