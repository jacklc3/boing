import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'navigation.dart';

DocumentReference<Map<String, dynamic>> get settingsDoc =>
  FirebaseFirestore.instance.collection("settings")
    .doc(FirebaseAuth.instance.currentUser!.uid);

Future<void> saveSettings(Map<String, Object> data) async {
  try {
    await settingsDoc.set(data, SetOptions(merge: true));
  } catch (e) {
    showMessage("Couldn't save your settings. Try again.");
  }
}
