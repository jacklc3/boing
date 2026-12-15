import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_location.dart';
import 'background_location_page.dart';
import 'friends_page.dart';
import 'functions.dart';
import 'location_service.dart';
import 'nearby.dart';
import 'network_display.dart';
import 'position_reporter.dart';
import 'profile_page.dart';
import 'friend_page.dart';
import 'push_notifications.dart';
import 'settings_page.dart';


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => HomePageState();
}

class HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const Duration foregroundInterval = Duration(minutes: 10);
  static const String backgroundExplainedKey = "backgroundLocationExplained";

  final PositionReporter reporter = PositionReporter();
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> nearbyStream =
    FirebaseFirestore.instance.collection("nearby").doc(uid).snapshots();
  Timer? locationTimer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? settingsSub;
  bool paused = false;
  bool reporting = false;
  String location = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ensureUserRecords();
    settingsSub = FirebaseFirestore.instance.collection("settings").doc(uid)
      .snapshots().listen(updatePaused);
    startServices();
  }

  Future<void> startServices() async {
    await initLocation();
    if (mounted) {
      await PushNotifications.instance.start(context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    locationTimer?.cancel();
    settingsSub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    PushNotifications.instance.refresh();
    if (locationTimer != null) {
      reportLocation();
    }
  }

  void updatePaused(DocumentSnapshot<Map<String, dynamic>> settings) {
    final nowPaused = settings.data()?["paused"] == true;
    final resumed = paused && !nowPaused;
    paused = nowPaused;
    if (resumed) {
      reporter.last = null;
      reportLocation();
    }
  }

  Future<void> signOut() async {
    locationTimer?.cancel();
    await PushNotifications.instance.signOut();
    await FirebaseAuth.instance.signOut();
  }

  Future<void> ensureUserRecords() async {
    try {
      await functions.httpsCallable("ensureUserRecords").call();
    } catch (e) {
      log(e.toString());
    }
  }

  Future<void> initLocation() async {
    if (!await Geolocator.isLocationServiceEnabled() && mounted) {
      showLocationServiceHint();
    }
    final permission = await requestForegroundLocation();
    if (!canLocate(permission) || !mounted) {
      return;
    }
    locationTimer = Timer.periodic(foregroundInterval, (_) => reportLocation());
    reportLocation();
    if (permission == LocationPermission.whileInUse) {
      await explainBackgroundLocation();
    }
    await syncBackgroundUpdates();
  }

  Future<void> explainBackgroundLocation() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(backgroundExplainedKey) == true || !mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    await preferences.setBool(backgroundExplainedKey, true);
    await navigator.push(MaterialPageRoute<bool>(
      builder: (BuildContext context) => const BackgroundLocationPage()
    ));
  }

  void showLocationServiceHint() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text("Turn on location to see friends nearby"),
      action: SnackBarAction(
        label: "Settings",
        onPressed: Geolocator.openLocationSettings,
      ),
    ));
  }

  Future<void> reportLocation() async {
    if (paused || reporting) {
      return;
    }
    reporting = true;
    try {
      final position = await currentPosition();
      if (position == null || !reporter.needsReport(
          position.latitude, position.longitude, DateTime.now())) {
        return;
      }
      final reported =
        await reporter.report(uid, position.latitude, position.longitude);
      if (mounted && reported != null) {
        setState(() {
          location = reported.label;
        });
      }
    } catch (e) {
      log(e.toString());
    } finally {
      reporting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text("Boing!!!"),
      ),
      drawer: Drawer(
        child: ListView(children: <Widget>[
          UserAccountsDrawerHeader(
            accountName: Text(FirebaseAuth.instance.currentUser?.displayName ?? ""),
            accountEmail: Text(location),
            currentAccountPicture: const CircleAvatar(
              backgroundColor: Colors.black26,
              child: Text(":)"),
            ),
            decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary)
          ),
          ListTile(
            title: const Text("Friends"),
            trailing: const Icon(Icons.people),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (BuildContext context) => const FriendsPage()
            ))
          ),
          ListTile(
            title: const Text("Profile"),
            trailing: const Icon(Icons.list_alt),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (BuildContext context) => const ProfilePage()
            ))
          ),
          ListTile(
            title: const Text("Settings"),
            trailing: const Icon(Icons.settings),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (BuildContext context) =>
                SettingsPage(position: reporter.last)
            ))
          ),
          ListTile(
            title: const Text("Log Out"),
            trailing: const Icon(Icons.exit_to_app),
            onTap: signOut,
          ),
        ])
      ),
      body: Column(children: <Widget>[
        Container(
          color: Theme.of(context).colorScheme.primary,
          width: MediaQuery.of(context).size.width,
          child: const Padding(
            padding: EdgeInsets.only(top: 15, bottom: 15),
            child: Center(child: Text(
              "Look who is in your area!",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 20,
              ),
            ))
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: nearbyStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final nearby = parseNearby(snapshot.data?.data());
              final now = DateTime.now();
              return ProfileList(
                ids: [for (final friend in nearby) friend.uid],
                subtitles: {
                  for (final friend in nearby)
                    friend.uid: togetherSince(friend.since, now),
                },
                noDataWidget: const Center(child: Text("No friends nearby yet")),
                tapCallback: (uid) => Navigator.of(context).push(MaterialPageRoute(
                  builder: (BuildContext context) => FriendPage(uid: uid)
                )),
              );
            },
          )
        ),
      ])
    );
  }
}