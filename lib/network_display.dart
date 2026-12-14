import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'friend_card.dart';
import 'stream_utils.dart';

Query<Map<String, dynamic>> idUpdate(Query<Map<String, dynamic>> query) {
  return query;
}

class NetworkDisplay extends StatelessWidget {
  final String group;
  final Widget noDataWidget;
  final Widget Function(String uid)? tickBuilder;
  final Widget Function(String uid)? crossBuilder;
  final void Function(String)? tapCallback;
  final Query<Map<String, dynamic>> Function(Query<Map<String, dynamic>>) queryUpdate;

  const NetworkDisplay({
    super.key,
    required this.group,
    required this.noDataWidget,
    this.tickBuilder,
    this.crossBuilder,
    this.tapCallback,
    this.queryUpdate = idUpdate,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: FirebaseFirestore.instance
        .collection("network")
        .doc(FirebaseAuth.instance.currentUser!.uid)
        .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        } else if (!snapshot.hasData || snapshot.data?.data() == null) {
          FirebaseFirestore.instance.collection("network")
            .doc(FirebaseAuth.instance.currentUser!.uid).set({
              "requests": [],
              "friends": [],
              },
              SetOptions(merge: true),
            );
          return noDataWidget;
        }
        final List ids = snapshot.data![group];
        if (ids.isEmpty) {
          return noDataWidget;
        }
        return StreamBuilder(
          stream: combineLatestLists([
            for (final idChunk in chunk(ids, 30))
              queryUpdate(FirebaseFirestore.instance
                .collection("data")
                .where(FieldPath.documentId, whereIn: idChunk))
                .snapshots()
                .map((query) => query.docs),
          ]).map((docs) => docs..sort((a, b) => a.id.compareTo(b.id))),
          builder: (context, reqSnapshot) {
            if (reqSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }
            if (!reqSnapshot.hasData || reqSnapshot.data!.isEmpty) {
              return noDataWidget;
            }
            final docs = reqSnapshot.data!;
            return ListView.builder(
              itemCount: docs.length,
              itemBuilder: (context, index) {
                return InkWell(
                  onTap: tapCallback == null ? null
                    : () => tapCallback!(docs[index].id),
                  child: Container( 
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey, width: 2.0),
                      )
                    ),
                    child: Row(children: <Widget>[
                      Expanded(child: FriendCard(
                        name: docs[index].data()["name"],
                        home: docs[index].data()["status"],
                        photo: docs[index].data()["photo"],
                      )),
                      if (tickBuilder != null)
                        tickBuilder!(docs[index].id),
                      if (crossBuilder != null)
                        crossBuilder!(docs[index].id),
                    ])
                  )
                );
              }
            );
          }
        );
      }
    );
  }
}