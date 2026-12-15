import 'package:boing/services/significant_location.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(SignificantLocation.channel,
      (call) async {
        calls.add(call.method);
        return null;
      });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(SignificantLocation.channel, null);
  });

  test('tells the platform it is ready and forwards locations', () async {
    final received = <(double, double)>[];
    await SignificantLocation.listen((lat, lng) async {
      received.add((lat, lng));
    });
    expect(calls, ['ready']);

    await messenger.handlePlatformMessage(
      SignificantLocation.channel.name,
      SignificantLocation.channel.codec.encodeMethodCall(
        const MethodCall('location', {'lat': 51.7543, 'lng': -1.2581})),
      (_) {});
    expect(received, [(51.7543, -1.2581)]);
  });

  test('starts and stops monitoring', () async {
    await SignificantLocation.start();
    await SignificantLocation.stop();
    expect(calls, ['start', 'stop']);
  });
}
