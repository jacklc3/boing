import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Network {
  final List<String> friends;
  final List<String> requests;

  const Network({required this.friends, required this.requests});

  factory Network.fromData(Map<String, dynamic>? data) {
    List<String> ids(String field) {
      final value = data?[field];
      return value is List ? value.whereType<String>().toList() : [];
    }
    return Network(friends: ids("friends"), requests: ids("requests"));
  }
}

Stream<Network> networkStream() =>
  FirebaseFirestore.instance.collection("network")
    .doc(FirebaseAuth.instance.currentUser!.uid).snapshots()
    .map((doc) => Network.fromData(doc.data()));

String requestMessage(String result) {
  switch (result) {
    case "added":
      return "Friend request sent";
    case "friends":
      return "You're already friends";
    case "requested":
      return "You've already sent them a request";
    case "notFound":
      return "No one has that code";
    case "self":
      return "That's your own code";
    case "notBoing":
      return "That isn't a Boing code";
    default:
      return "Couldn't send the request. Try again.";
  }
}
