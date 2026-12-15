import 'package:material_ui/material_ui.dart';

import '../data/nearby.dart';
import '../data/network.dart';
import '../data/profiles.dart';
import '../services/functions.dart';
import '../services/navigation.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/chips.dart';
import '../widgets/empty_state.dart';
import '../widgets/profiles_builder.dart';
import '../widgets/segmented_tabs.dart';
import 'add_friend_screen.dart';
import 'friend_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => FriendsScreenState();
}

class FriendsScreenState extends State<FriendsScreen> {
  final Stream<Network> network = networkStream();
  final Stream<List<NearbyFriend>> nearby = nearbyStream();
  final Set<String> responding = {};
  int tab = 0;

  Future<void> respond(String function, String uid) async {
    setState(() { responding.add(uid); });
    try {
      await functions.httpsCallable(function).call({"uid": uid});
    } catch (e) {
      showMessage("Something went wrong. Try again.");
    }
    if (mounted) {
      setState(() { responding.remove(uid); });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: StreamBuilder(
        stream: network,
        builder: (context, snapshot) {
          final network = snapshot.data;
          return ListView(
            padding: pagePadding,
            children: [
              Row(children: [
                Expanded(child: Text("Friends",
                  style: Theme.of(context).textTheme.displayMedium)),
                FilledButton.icon(
                  style: compact,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (BuildContext context) => const AddFriendScreen(),
                    )),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text("Add"),
                ),
              ]),
              const SizedBox(height: 18),
              SegmentedTabs(
                tabs: [
                  const SegmentedTab("Friends"),
                  SegmentedTab("Requests",
                    badge: network?.requests.length ?? 0),
                ],
                selected: tab,
                onChanged: (index) => setState(() { tab = index; }),
              ),
              const SizedBox(height: 18),
              if (network == null)
                const Loading()
              else if (tab == 0)
                friendList(network.friends)
              else
                requestList(network.requests),
            ],
          );
        },
      ),
    );
  }

  Widget friendList(List<String> uids) {
    if (uids.isEmpty) {
      return const EmptyState(
        title: "No friends yet",
        message: "Tap Add to share your code or scan a friend's.",
      );
    }
    return ProfilesBuilder(
      uids: uids,
      builder: (context, profiles) => StreamBuilder(
        stream: nearby,
        builder: (context, snapshot) {
          final around = {for (final f in snapshot.data ?? []) f.uid};
          return CardList(children: [
            for (final profile in byName(profiles.values))
              FriendRow(profile: profile, nearby: around.contains(profile.uid)),
          ]);
        },
      ),
    );
  }

  Widget requestList(List<String> uids) {
    if (uids.isEmpty) {
      return const EmptyState(
        title: "You're all caught up",
        message: "New friend requests show up here.",
      );
    }
    return ProfilesBuilder(
      uids: uids,
      builder: (context, profiles) => Column(children: [
        for (final profile in byName(profiles.values)) ...[
          RequestCard(
            profile: profile,
            busy: responding.contains(profile.uid),
            onAccept: () => respond("acceptFriendRequest", profile.uid),
            onDecline: () => respond("declineFriendRequest", profile.uid),
          ),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }
}

class FriendRow extends StatelessWidget {
  final Profile profile;
  final bool nearby;

  const FriendRow({super.key, required this.profile, required this.nearby});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(FriendScreen.route(profile.uid)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(children: [
          Avatar(name: profile.name, size: 44),
          const SizedBox(width: 14),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(profile.name, style: textTheme.titleSmall),
              if (profile.status.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(profile.status, style: textTheme.bodySmall,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ],
          )),
          if (nearby) ...[
            const SizedBox(width: 8),
            const Pill("Nearby", small: true),
          ],
        ]),
      ),
    );
  }
}

class RequestCard extends StatelessWidget {
  final Profile profile;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const RequestCard({super.key, required this.profile, required this.busy,
    required this.onAccept, required this.onDecline});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(children: [
        Avatar(name: profile.name, size: 44),
        const SizedBox(width: 12),
        Expanded(child: Text(profile.name, style: textTheme.titleSmall,
          maxLines: 1, overflow: TextOverflow.ellipsis)),
        IconButton.outlined(
          style: IconButton.styleFrom(
            foregroundColor: BoingColors.muted,
            side: const BorderSide(color: BoingColors.outline, width: 1.5),
          ),
          tooltip: "Decline",
          onPressed: busy ? null : onDecline,
          icon: const Icon(Icons.close_rounded, size: 20),
        ),
        const SizedBox(width: 8),
        FilledButton(
          style: compact,
          onPressed: busy ? null : onAccept,
          child: const Text("Accept"),
        ),
      ]),
    );
  }
}
