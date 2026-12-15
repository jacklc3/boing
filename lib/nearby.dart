import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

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
  ]..sort((a, b) => a.uid.compareTo(b.uid));
}

String togetherSince(DateTime since, DateTime now) {
  final sameDay = since.year == now.year
    && since.month == now.month
    && since.day == now.day;
  final format = sameDay ? DateFormat.Hm() : DateFormat.MMMd();
  return "Together since ${format.format(since)}";
}
