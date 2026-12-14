import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'background_location_page.dart';
import 'muted_places.dart';
import 'position_reporter.dart';

class SettingsPage extends StatelessWidget {
  final ReportedPosition? position;

  const SettingsPage({super.key, required this.position});

  DocumentReference<Map<String, dynamic>> get settings =>
    FirebaseFirestore.instance
      .collection("settings")
      .doc(FirebaseAuth.instance.currentUser!.uid);

  Future<void> save(BuildContext context, Map<String, Object> data) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await settings.set(data, SetOptions(merge: true));
    } catch (e) {
      messenger.showSnackBar(const SnackBar(
        content: Text("Failed to save settings"),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text("Settings"),
      ),
      body: StreamBuilder(
        stream: settings.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data?.data();
          final paused = data?["paused"] == true;
          final places = readMutedPlaces(data);
          final current = position;
          return ListView(children: [
            SwitchListTile(
              title: const Text("Pause sharing"),
              subtitle: const Text(
                "Friends won't see you nearby and you won't get "
                "notifications"),
              value: paused,
              onChanged: (value) => save(context, {"paused": value}),
            ),
            const BackgroundUpdatesTile(),
            const Divider(),
            const ListTile(
              title: Text("Muted places"),
              subtitle: Text(
                "You won't be notified while you're in one of these places. "
                "Friends still will be."),
            ),
            for (final place in places)
              ListTile(
                leading: const Icon(Icons.notifications_off_outlined),
                title: Text(place["label"] ?? "Unnamed place"),
                subtitle: Text("Within ${place["radius"]} km"),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: "Remove",
                  onPressed: () => save(context, {
                    "mutedPlaces": FieldValue.arrayRemove([place]),
                  }),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.add_location_alt_outlined),
              title: const Text("Mute my current location"),
              subtitle: Text(current == null
                ? "Waiting for your location"
                : places.length >= maxMutedPlaces
                  ? "You can mute up to $maxMutedPlaces places"
                  : current.label),
              enabled: current != null && places.length < maxMutedPlaces,
              onTap: current == null ? null : () => addPlace(context, current),
            ),
          ]);
        },
      ),
    );
  }

  Future<void> addPlace(BuildContext context, ReportedPosition current) async {
    final place = await showDialog<Map<String, Object>>(
      context: context,
      builder: (dialogContext) => MutePlaceDialog(position: current),
    );
    if (place != null && context.mounted) {
      await save(context, {
        "mutedPlaces": FieldValue.arrayUnion([place]),
      });
    }
  }
}

class MutePlaceDialog extends StatefulWidget {
  final ReportedPosition position;

  const MutePlaceDialog({super.key, required this.position});

  @override
  State<MutePlaceDialog> createState() => MutePlaceDialogState();
}

class MutePlaceDialogState extends State<MutePlaceDialog> {
  late final TextEditingController label =
    TextEditingController(text: widget.position.label);
  int radius = 10;

  @override
  void dispose() {
    label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Mute this place"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: label,
            maxLength: 100,
            decoration: const InputDecoration(labelText: "Label"),
          ),
          DropdownButtonFormField<int>(
            initialValue: radius,
            decoration: const InputDecoration(labelText: "Radius"),
            items: [
              for (final km in mutedRadiiKm)
                DropdownMenuItem(value: km, child: Text("$km km")),
            ],
            onChanged: (value) => setState(() {
              radius = value ?? radius;
            }),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context, mutedPlace(widget.position, radius, label.text)),
          child: const Text("Mute"),
        ),
      ],
    );
  }
}

class BackgroundUpdatesTile extends StatefulWidget {
  const BackgroundUpdatesTile({super.key});

  @override
  State<BackgroundUpdatesTile> createState() => BackgroundUpdatesTileState();
}

class BackgroundUpdatesTileState extends State<BackgroundUpdatesTile> {
  late Future<LocationPermission> permission = Geolocator.checkPermission();

  Future<void> change() async {
    await Navigator.of(context).push(MaterialPageRoute<bool>(
      builder: (BuildContext context) => const BackgroundLocationPage()
    ));
    setState(() {
      permission = Geolocator.checkPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: permission,
      builder: (context, snapshot) {
        final always = snapshot.data == LocationPermission.always;
        return ListTile(
          title: const Text("Background updates"),
          subtitle: Text(always
            ? "On: boing checks your area about once an hour"
            : "Off: boing only updates while it is open"),
          trailing: always ? const Icon(Icons.check) : null,
          onTap: always ? null : change,
        );
      },
    );
  }
}
