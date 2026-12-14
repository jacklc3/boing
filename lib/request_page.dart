import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'network_display.dart';

class RequestPage extends StatelessWidget {
  const RequestPage({super.key});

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
            onPressed: () async {
              String uid = FirebaseAuth.instance.currentUser!.uid;
              var network = FirebaseFirestore.instance.collection("network");
              var batch = FirebaseFirestore.instance.batch();
              batch.set(
                network.doc(uid),
                {
                  "requests": FieldValue.arrayRemove([requesterUid]),
                  "friends": FieldValue.arrayUnion([requesterUid]),
                },
                SetOptions(merge: true),
              );
              batch.set(
                network.doc(requesterUid),
                {"friends": FieldValue.arrayUnion([uid])},
                SetOptions(merge: true),
              );
              await batch.commit();
            }
          ),
        crossBuilder: (requesterUid) =>
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: "Ignore",
            onPressed: () async {
              FirebaseFirestore.instance
                .collection("network")
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .update({
                  "requests": FieldValue.arrayRemove([
                    requesterUid
                  ])
                });
            },
          ),
      )
    );
  }
}