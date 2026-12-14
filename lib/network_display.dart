import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'friend_card.dart';
import 'stream_utils.dart';

class NetworkDisplay extends StatelessWidget {
  final String group;
  final Widget noDataWidget;
  final Widget Function(String uid)? tickBuilder;
  final Widget Function(String uid)? crossBuilder;
  final void Function(String)? tapCallback;

  const NetworkDisplay({
    super.key,
    required this.group,
    required this.noDataWidget,
    this.tickBuilder,
    this.crossBuilder,
    this.tapCallback,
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
          return noDataWidget;
        }
        return ProfileList(
          ids: List<String>.from(snapshot.data![group]),
          noDataWidget: noDataWidget,
          tickBuilder: tickBuilder,
          crossBuilder: crossBuilder,
          tapCallback: tapCallback,
        );
      }
    );
  }
}

class ProfileList extends StatelessWidget {
  final List<String> ids;
  final Map<String, String> subtitles;
  final Widget noDataWidget;
  final Widget Function(String uid)? tickBuilder;
  final Widget Function(String uid)? crossBuilder;
  final void Function(String)? tapCallback;

  const ProfileList({
    super.key,
    required this.ids,
    this.subtitles = const {},
    required this.noDataWidget,
    this.tickBuilder,
    this.crossBuilder,
    this.tapCallback,
  });

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) {
      return noDataWidget;
    }
    return StreamBuilder(
      stream: combineLatestLists([
        for (final idChunk in chunk(ids, 30))
          FirebaseFirestore.instance
            .collection("data")
            .where(FieldPath.documentId, whereIn: idChunk)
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
                    home: subtitles[docs[index].id]
                      ?? docs[index].data()["status"],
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
}
