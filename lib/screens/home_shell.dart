import 'dart:async';
import 'dart:developer';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/geo.dart';
import '../data/network.dart';
import '../services/background_location.dart';
import '../services/friend_links.dart';
import '../services/functions.dart';
import '../services/location_service.dart';
import '../services/position_reporter.dart';
import '../services/push_notifications.dart';
import '../services/settings.dart';
import '../theme/colors.dart';
import 'add_friend_screen.dart';
import 'background_location_screen.dart';
import 'friends_screen.dart';
import 'nearby_screen.dart';
import 'you_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const Duration foregroundInterval = Duration(minutes: 10);
  static const String backgroundExplainedKey = "backgroundLocationExplained";
  static const String lastPlaceKey = "lastPlace";

  final PositionReporter reporter = PositionReporter();
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  final Stream<Network> network = networkStream();
  Timer? locationTimer;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? settingsSub;
  int tab = 0;
  bool paused = false;
  bool reporting = false;
  bool locationOff = false;
  String? place;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ensureUserRecords();
    loadLastPlace();
    settingsSub = settingsDoc.snapshots().listen(updatePaused);
    pendingFriendCode.addListener(openFriendLink);
    WidgetsBinding.instance.addPostFrameCallback((_) => openFriendLink());
    startServices();
  }

  Future<void> openFriendLink() async {
    final code = pendingFriendCode.value;
    if (code == null || !mounted) {
      return;
    }
    pendingFriendCode.value = null;
    await confirmFriendLink(context, code);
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
    pendingFriendCode.removeListener(openFriendLink);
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
    if (locationOff) {
      retryLocation();
    } else if (locationTimer != null) {
      reportLocation();
    }
  }

  void updatePaused(DocumentSnapshot<Map<String, dynamic>> settings) {
    final nowPaused = settings.data()?["paused"] == true;
    final resumed = paused && !nowPaused;
    setState(() { paused = nowPaused; });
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

  Future<void> loadLastPlace() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(lastPlaceKey);
    if (mounted && place == null && saved != null) {
      setState(() { place = saved; });
    }
  }

  Future<void> initLocation() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    final permission = await requestForegroundLocation();
    if (!mounted) {
      return;
    }
    setState(() { locationOff = !serviceOn || !canLocate(permission); });
    if (!canLocate(permission)) {
      return;
    }
    startReporting();
    if (permission == LocationPermission.whileInUse) {
      await explainBackgroundLocation();
    }
    await syncBackgroundUpdates();
  }

  Future<void> retryLocation() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();
    if (!mounted || !serviceOn || !canLocate(permission)) {
      return;
    }
    setState(() { locationOff = false; });
    startReporting();
  }

  void startReporting() {
    locationTimer ??=
      Timer.periodic(foregroundInterval, (_) => reportLocation());
    reportLocation();
  }

  Future<void> explainBackgroundLocation() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getBool(backgroundExplainedKey) == true || !mounted) {
      return;
    }
    final navigator = Navigator.of(context);
    await preferences.setBool(backgroundExplainedKey, true);
    await navigator.push(MaterialPageRoute<void>(
      builder: (BuildContext context) => const BackgroundLocationScreen()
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
      if (reported != null) {
        final city = cityOf(reported.label);
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString(lastPlaceKey, city);
        if (mounted) {
          setState(() { place = city; });
        }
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
      body: IndexedStack(index: tab, children: [
        NearbyScreen(
          place: place,
          paused: paused,
          locationOff: locationOff,
          onResume: () => saveSettings({"paused": false}),
        ),
        const FriendsScreen(),
        YouScreen(position: reporter.last, onSignOut: signOut),
      ]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: BoingColors.border)),
        ),
        child: StreamBuilder(
          stream: network,
          builder: (context, snapshot) {
            final requests = snapshot.data?.requests.length ?? 0;
            Widget friendsIcon(IconData icon) => Badge.count(
              count: requests,
              isLabelVisible: requests > 0,
              child: Icon(icon),
            );
            return NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: (index) =>
                setState(() { tab = index; }),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.place_outlined),
                  selectedIcon: Icon(Icons.place),
                  label: "Nearby",
                ),
                NavigationDestination(
                  icon: friendsIcon(Icons.group_outlined),
                  selectedIcon: friendsIcon(Icons.group),
                  label: "Friends",
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: "You",
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
