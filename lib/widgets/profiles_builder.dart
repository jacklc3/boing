import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/profiles.dart';
import 'empty_state.dart';

class ProfilesBuilder extends StatefulWidget {
  final List<String> uids;
  final Widget Function(BuildContext context, Map<String, Profile> profiles)
    builder;

  const ProfilesBuilder({super.key, required this.uids,
    required this.builder});

  @override
  State<ProfilesBuilder> createState() => ProfilesBuilderState();
}

class ProfilesBuilderState extends State<ProfilesBuilder> {
  late Stream<Map<String, Profile>> stream = profilesStream(widget.uids);

  @override
  void didUpdateWidget(ProfilesBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!setEquals(widget.uids.toSet(), oldWidget.uids.toSet())) {
      stream = profilesStream(widget.uids);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: stream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Loading();
        }
        return widget.builder(context, snapshot.data!);
      },
    );
  }
}
