import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'services/background_location.dart';
import 'services/friend_links.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(fontLicenses);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  try {
    await GoogleSignIn.instance.initialize();
  } catch (e) {
    log(e.toString());
  }
  try {
    await initBackgroundLocation();
  } catch (e) {
    log(e.toString());
  }
  listenForFriendLinks();
  runApp(const Application());
}

Stream<LicenseEntry> fontLicenses() async* {
  for (final (family, file) in [
    ("Inter", "Inter-OFL.txt"),
    ("Bricolage Grotesque", "BricolageGrotesque-OFL.txt"),
  ]) {
    final text = await rootBundle.loadString("assets/licenses/$file");
    yield LicenseEntryWithLineBreaks([family], text);
  }
}
