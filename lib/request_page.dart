import 'dart:developer';

import 'package:flutter/material.dart';

import 'functions.dart';
import 'network_display.dart';

class RequestPage extends StatelessWidget {
  const RequestPage({super.key});

  Future<void> respond(String function, String requesterUid) async {
    try {
      await functions.httpsCallable(function).call({"uid": requesterUid});
    } catch (e) {
      log(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Friend Requests"),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: NetworkDisplay(
        group: "requests",
        noDataWidget: const Center(child: Text("No new requests")),
        tickBuilder: (requesterUid) =>
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: "Confirm",
            onPressed: () => respond("acceptFriendRequest", requesterUid),
          ),
        crossBuilder: (requesterUid) =>
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: "Ignore",
            onPressed: () => respond("declineFriendRequest", requesterUid),
          ),
      )
    );
  }
}
