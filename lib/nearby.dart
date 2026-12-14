import 'package:cloud_firestore/cloud_firestore.dart';

import 'geo.dart';

class NearbyFriend {
  final String uid;
  final String location;
  final DateTime since;
  final DateTime time;

  const NearbyFriend(this.uid, this.location, this.since, this.time);
}

List<NearbyFriend> parseNearby(Map<String, dynamic>? data, DateTime now) {
  final friends = data?["friends"];
  if (friends is! Map) {
    return [];
  }
  return [
    for (final MapEntry(:key, :value) in friends.entries)
      if (value is Map
          && value["location"] is String
          && value["since"] is Timestamp
          && value["time"] is Timestamp
          && isFresh((value["time"] as Timestamp).toDate(), now))
        NearbyFriend(
          key as String,
          value["location"] as String,
          (value["since"] as Timestamp).toDate(),
          (value["time"] as Timestamp).toDate(),
        ),
  ]..sort((a, b) => a.uid.compareTo(b.uid));
}
