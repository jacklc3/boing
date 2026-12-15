import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NearbyFriend {
  final String uid;
  final DateTime since;

  const NearbyFriend(this.uid, this.since);
}

List<NearbyFriend> parseNearby(Map<String, dynamic>? data) {
  final friends = data?["friends"];
  if (friends is! Map) {
    return [];
  }
  return [
    for (final MapEntry(:key, :value) in friends.entries)
      if (value is Map && value["since"] is Timestamp)
        NearbyFriend(key as String, (value["since"] as Timestamp).toDate()),
  ];
}

Stream<List<NearbyFriend>> nearbyStream() =>
  FirebaseFirestore.instance.collection("nearby")
    .doc(FirebaseAuth.instance.currentUser!.uid).snapshots()
    .map((doc) => parseNearby(doc.data()));

String nearbyFor(DateTime since, DateTime now) {
  final elapsed = now.difference(since);
  final (count, unit) = elapsed.inHours < 1
    ? (elapsed.inMinutes < 1 ? 1 : elapsed.inMinutes, "minute")
    : elapsed.inDays < 1
      ? (elapsed.inHours, "hour")
      : (elapsed.inDays, "day");
  return "Nearby for $count $unit${count == 1 ? "" : "s"}";
}
