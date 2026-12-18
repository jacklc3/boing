import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const int maxReportLength = 1000;

Map<String, Object> reportData({required String from, String? about,
    required String message}) {
  return {
    "from": from,
    if (about != null) "about": about,
    "message": message.trim(),
  };
}

Future<void> sendReport({String? about, required String message}) {
  final uid = FirebaseAuth.instance.currentUser!.uid;
  return FirebaseFirestore.instance.collection("reports").add({
    ...reportData(from: uid, about: about, message: message),
    "time": FieldValue.serverTimestamp(),
  });
}
