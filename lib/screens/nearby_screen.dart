import 'package:material_ui/material_ui.dart';

import '../data/nearby.dart';
import '../data/network.dart';
import '../data/profiles.dart';
import '../services/location_service.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/cards.dart';
import '../widgets/chips.dart';
import '../widgets/empty_state.dart';
import '../widgets/logo.dart';
import '../widgets/minute_ticker.dart';
import '../widgets/profiles_builder.dart';
import 'add_friend_screen.dart';
import 'friend_screen.dart';

class NearbyScreen extends StatelessWidget {
  final String? place;
  final bool paused;
  final bool locationOff;
  final VoidCallback onResume;

  const NearbyScreen({super.key, required this.place, required this.paused,
    required this.locationOff, required this.onResume});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: pagePadding,
        children: [
          NearbyHeader(place: place),
          const SizedBox(height: 20),
          if (paused)
            PausedCard(onResume: onResume)
          else ...[
            if (locationOff) ...[
              const LocationOffCard(),
              const SizedBox(height: 20),
            ],
            const NearbyList(),
          ],
        ],
      ),
    );
  }
}

class NearbyHeader extends StatelessWidget {
  final String? place;

  const NearbyHeader({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("You're in", style: textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text(place ?? "…", style: textTheme.displayMedium),
      ],
    );
  }
}

class PausedCard extends StatelessWidget {
  final VoidCallback onResume;

  const PausedCard({super.key, required this.onResume});

  @override
  Widget build(BuildContext context) {
    return NoticeCard(
      art: const Icon(Icons.pause_circle_outline_rounded, size: 36,
        color: BoingColors.primary),
      title: "Sharing is paused",
      message: "Friends can't see you're around, and you won't be notified "
        "about them.",
      action: FilledButton(
        onPressed: onResume,
        child: const Text("Resume sharing"),
      ),
    );
  }
}

class NobodyAroundCard extends StatelessWidget {
  final bool hasFriends;

  const NobodyAroundCard({super.key, required this.hasFriends});

  @override
  Widget build(BuildContext context) {
    const logo = SizedBox(width: 132, child: FittedBox(child: BoingLogo()));
    if (hasFriends) {
      return const NoticeCard(
        art: logo,
        title: "No friends around",
        message: "We'll let you know when they're nearby.",
      );
    }
    return NoticeCard(
      art: logo,
      title: "No friends yet",
      message: "Add friends to see when they're nearby.",
      action: FilledButton.icon(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (BuildContext context) => const AddFriendScreen(),
        )),
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
        label: const Text("Add friends"),
      ),
    );
  }
}

class NoticeCard extends StatelessWidget {
  final Widget art;
  final String title;
  final String message;
  final Widget? action;

  const NoticeCard({super.key, required this.art, required this.title,
    required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      decoration: BoxDecoration(
        color: BoingColors.tint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(children: [
        art,
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: BoingColors.inkSoft)),
        if (action != null) ...[
          const SizedBox(height: 20),
          action!,
        ],
      ]),
    );
  }
}

class LocationOffCard extends StatelessWidget {
  const LocationOffCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const CardList(children: [
      ActionRow(
        icon: Icons.location_off_outlined,
        title: "Location is off",
        subtitle: "Turn it on to find friends nearby",
        trailing: Padding(
          padding: EdgeInsets.only(right: 12),
          child: Icon(Icons.chevron_right_rounded, color: BoingColors.muted),
        ),
        onTap: openLocationSettings,
      ),
    ]);
  }
}

class NearbyList extends StatefulWidget {
  const NearbyList({super.key});

  @override
  State<NearbyList> createState() => NearbyListState();
}

class NearbyListState extends State<NearbyList> {
  final Stream<List<NearbyFriend>> nearby = nearbyStream();
  final Stream<Network> network = networkStream();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: nearby,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Loading();
        }
        final nearby = snapshot.data!;
        if (nearby.isEmpty) {
          return StreamBuilder(
            stream: network,
            builder: (context, snapshot) => snapshot.hasData
              ? NobodyAroundCard(
                  hasFriends: snapshot.data!.friends.isNotEmpty)
              : const Loading(),
          );
        }
        return ProfilesBuilder(
          uids: [for (final friend in nearby) friend.uid],
          builder: (context, people) {
            final friends = nearby.where((f) => people.containsKey(f.uid))
              .toList()..sort((a, b) => b.since.compareTo(a.since));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AroundHeading(count: friends.length),
                for (final friend in friends) ...[
                  const SizedBox(height: 12),
                  NearbyCard(
                    profile: people[friend.uid]!,
                    since: friend.since,
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class AroundHeading extends StatelessWidget {
  final int count;

  const AroundHeading({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Dot(glow: true),
      ),
      const SizedBox(width: 8),
      Text(count == 1 ? "1 friend is around" : "$count friends are around",
        style: body(15, FontWeight.w600, color: BoingColors.inkSoft)),
    ]);
  }
}

class NearbyCard extends StatelessWidget {
  final Profile profile;
  final DateTime since;

  const NearbyCard({super.key, required this.profile, required this.since});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(FriendScreen.route(profile.uid)),
      child: Row(children: [
        Avatar(name: profile.name),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(profile.name, style: textTheme.titleMedium),
            if (profile.status.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(profile.status, style: textTheme.bodySmall,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
            const SizedBox(height: 3),
            MinuteTicker(builder: (context, now) => Text(
              nearbyFor(since, now),
              style: body(13, FontWeight.w500, color: BoingColors.primary))),
          ],
        )),
      ]),
    );
  }
}
