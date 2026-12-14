import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'background_location.dart';
import 'constants.dart';

class BackgroundLocationPage extends StatelessWidget {
  const BackgroundLocationPage({super.key});

  String get choice => Platform.isIOS ? "Always" : "Allow all the time";

  Future<void> allow(BuildContext context) async {
    final navigator = Navigator.of(context);
    await Geolocator.requestPermission();
    navigator.pop(await syncBackgroundUpdates());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text("Background updates"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.travel_explore, size: 80),
            verticalSpaceRegular,
            Text(
              "Find friends even when boing is closed",
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            verticalSpaceRegular,
            Text(
              "To notify you when a friend is nearby, boing checks your "
              "approximate location about once an hour in the background. "
              "Only your area, rounded to about 1 km, leaves your phone, and "
              "friends only ever see your town.\n\n"
              "On the next screen, choose \"$choice\". You can pause sharing "
              "in Settings at any time.",
              style: bodyStyle,
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: () => allow(context),
              child: const Text("Continue"),
            ),
            verticalSpaceSmall,
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Only while boing is open"),
            ),
          ],
        ),
      ),
    );
  }
}
