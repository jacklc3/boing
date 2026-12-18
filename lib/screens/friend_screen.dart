import 'package:material_ui/material_ui.dart';

import '../data/nearby.dart';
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
import '../widgets/minute_ticker.dart';
import '../widgets/sheets.dart';
import 'report_sheet.dart';

class FriendScreen extends StatefulWidget {
  final String uid;

  const FriendScreen({super.key, required this.uid});

  static MaterialPageRoute<void> route(String uid) =>
    MaterialPageRoute(builder: (context) => FriendScreen(uid: uid));

  @override
  State<FriendScreen> createState() => FriendScreenState();
}

class FriendScreenState extends State<FriendScreen> {
  late final Stream<Profile> profile = profileStream(widget.uid);
  final Stream<List<NearbyFriend>> nearby = nearbyStream();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder(
          stream: profile,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Loading();
            }
            final friend = snapshot.data!;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const CircleBackButton(),
                    const Spacer(),
                    MoreButton(items: [
                      MoreItem(
                        icon: Icons.flag_outlined,
                        label: "Report",
                        onSelected: () =>
                          showReportSheet(context, about: friend),
                      ),
                      MoreItem(
                        icon: Icons.person_remove_outlined,
                        label: "Remove friend",
                        danger: true,
                        onSelected: () => remove(friend),
                      ),
                    ]),
                  ]),
                  Expanded(child: SingleChildScrollView(
                    padding: const EdgeInsets.only(top: 24, bottom: 24),
                    child: FriendDetails(profile: friend, nearby: nearby),
                  )),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> remove(Profile friend) async {
    final name = friend.name.isEmpty ? "this friend" : friend.name;
    final navigator = Navigator.of(context);
    final confirmed = await confirmSheet(context,
      title: "Remove $name?",
      message: "You'll stop being notified about each other.",
      confirmLabel: "Remove",
    );
    if (!confirmed) {
      return;
    }
    try {
      await functions.httpsCallable("removeFriend").call({"uid": widget.uid});
      navigator.pop();
    } catch (e) {
      showMessage("Couldn't remove this friend. Try again.");
    }
  }
}

class FriendDetails extends StatelessWidget {
  final Profile profile;
  final Stream<List<NearbyFriend>> nearby;

  const FriendDetails({super.key, required this.profile,
    required this.nearby});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: Avatar(name: profile.name, size: 128, ringed: true)),
        const SizedBox(height: 22),
        Text(profile.name, textAlign: TextAlign.center,
          style: textTheme.displaySmall),
        StreamBuilder(
          stream: nearby,
          builder: (context, snapshot) {
            final match = snapshot.data
              ?.where((friend) => friend.uid == profile.uid).firstOrNull;
            if (match == null) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Center(child: MinuteTicker(builder: (context, now) =>
                Pill(nearbyFor(match.since, now), dot: true))),
            );
          },
        ),
        if (profile.status.isNotEmpty) ...[
          const SizedBox(height: 28),
          SurfaceCard(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Overline("Status"),
              const SizedBox(height: 6),
              Text(profile.status, style: body(18, FontWeight.w400,
                height: 1.45, color: BoingColors.ink)),
            ],
          )),
        ],
        if (profile.from.isNotEmpty || profile.based.isNotEmpty) ...[
          const SizedBox(height: 12),
          CardList(children: [
            if (profile.from.isNotEmpty)
              InfoRow(label: "From", value: profile.from),
            if (profile.based.isNotEmpty)
              InfoRow(label: "Based", value: profile.based),
          ]),
        ],
      ],
    );
  }
}
