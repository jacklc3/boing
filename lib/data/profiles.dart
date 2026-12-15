import 'package:cloud_firestore/cloud_firestore.dart';

import 'stream_utils.dart';

const int maxNameLength = 40;
const int maxStatusLength = 100;
const int maxPlaceLength = 40;

class Profile {
  final String uid;
  final String name;
  final String status;
  final String from;
  final String based;

  const Profile(this.uid, {this.name = "", this.status = "", this.from = "",
    this.based = ""});

  factory Profile.fromData(String uid, Map<String, dynamic>? data) {
    String text(String field) {
      final value = data?[field];
      return value is String ? value.trim() : "";
    }
    return Profile(uid, name: text("name"), status: text("status"),
      from: text("from"), based: text("based"));
  }
}

CollectionReference<Map<String, dynamic>> get profiles =>
  FirebaseFirestore.instance.collection("data");

Stream<Profile> profileStream(String uid) =>
  profiles.doc(uid).snapshots()
    .map((doc) => Profile.fromData(doc.id, doc.data()));

Stream<Map<String, Profile>> profilesStream(List<String> uids) {
  return combineLatestLists([
    for (final ids in chunk(uids, 30))
      profiles.where(FieldPath.documentId, whereIn: ids).snapshots()
        .map((query) => query.docs),
  ]).map((docs) => {
    for (final doc in docs) doc.id: Profile.fromData(doc.id, doc.data()),
  });
}

List<Profile> byName(Iterable<Profile> people) {
  return people.toList()..sort((a, b) {
    final order = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return order != 0 ? order : a.uid.compareTo(b.uid);
  });
}
