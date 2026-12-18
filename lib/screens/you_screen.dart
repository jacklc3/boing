import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/geo.dart';
import '../data/muted_places.dart';
import '../data/profiles.dart';
import '../services/apple_auth.dart';
import '../services/friend_links.dart';
import '../services/functions.dart';
import '../services/navigation.dart';
import '../services/position_reporter.dart';
import '../services/push_notifications.dart';
import '../services/settings.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/cards.dart';
import '../widgets/empty_state.dart';
import '../widgets/fields.dart';
import '../widgets/sheets.dart';
import 'authentication_layout.dart';
import 'background_location_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_sheet.dart';
import 'report_sheet.dart';

class YouScreen extends StatefulWidget {
  final ReportedPosition? position;
  final Future<void> Function() onSignOut;

  const YouScreen({super.key, required this.position,
    required this.onSignOut});

  @override
  State<YouScreen> createState() => YouScreenState();
}

class YouScreenState extends State<YouScreen> {
  final User user = FirebaseAuth.instance.currentUser!;
  late final Stream<Profile> profile = profileStream(user.uid);
  final Stream<DocumentSnapshot<Map<String, dynamic>>> settings =
    settingsDoc.snapshots();

  bool get usesPassword =>
    user.providerData.any((info) => info.providerId == "password");

  void edit(Profile current) {
    showSheet<void>(context,
      (sheetContext) => EditProfileSheet(profile: current));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: StreamBuilder(
        stream: profile,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Loading();
          }
          final me = snapshot.data!;
          return ListView(
            padding: pagePadding,
            children: [
              ProfileHeader(profile: me, onEdit: () => edit(me)),
              const SizedBox(height: 22),
              StatusCard(status: me.status, onTap: () => edit(me)),
              const SizedBox(height: 22),
              PlacesCard(profile: me, onTap: () => edit(me)),
              const SizedBox(height: 22),
              StreamBuilder(
                stream: settings,
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Section(
                        title: "Sharing",
                        child: CardList(children: [
                          const BackgroundUpdatesRow(),
                          SwitchRow(
                            title: "Pause sharing",
                            subtitle: "Hide from friends and stop notifications",
                            value: data?["paused"] == true,
                            onChanged: (value) =>
                              saveSettings({"paused": value}),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 22),
                      QuietPlaces(
                        places: readMutedPlaces(data),
                        position: widget.position,
                        onSave: saveSettings,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              Section(
                title: "Account",
                child: CardList(children: [
                  InfoRow(label: "Email", value: user.email ?? ""),
                  if (usesPassword)
                    ActionRow(
                      title: "Change password",
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (BuildContext context) =>
                          const ChangePasswordScreen())),
                    ),
                  ActionRow(
                    title: "Report a concern",
                    onTap: () => showReportSheet(context),
                  ),
                  ActionRow(
                    title: "Privacy policy",
                    onTap: () => launchUrl(Uri.https(siteHost, "/privacy")),
                  ),
                  ActionRow(title: "Log out", onTap: widget.onSignOut),
                ]),
              ),
              const SizedBox(height: 12),
              Center(child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: BoingColors.danger,
                  textStyle: body(15, FontWeight.w600)),
                onPressed: () => deleteAccount(context, user),
                child: const Text("Delete account"),
              )),
            ],
          );
        },
      ),
    );
  }
}

class ProfileHeader extends StatelessWidget {
  final Profile profile;
  final VoidCallback onEdit;

  const ProfileHeader({super.key, required this.profile,
    required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Avatar(name: profile.name, size: 80),
      const SizedBox(width: 16),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(profile.name, style: Theme.of(context).textTheme.headlineLarge),
          TextButton(
            style: link,
            onPressed: onEdit,
            child: const Text("Edit profile"),
          ),
        ],
      )),
    ]);
  }
}

class StatusCard extends StatelessWidget {
  final String status;
  final VoidCallback onTap;

  const StatusCard({super.key, required this.status, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "Edit status",
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Overline("Status"),
            const SizedBox(height: 4),
            Text(
              status.isEmpty ? "What are you up to?" : status,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: status.isEmpty ? BoingColors.muted : null),
            ),
          ],
        ),
      ),
    );
  }
}

class PlacesCard extends StatelessWidget {
  final Profile profile;
  final VoidCallback onTap;

  const PlacesCard({super.key, required this.profile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    String orNotSet(String value) => value.isEmpty ? "Not set" : value;
    return Card(
      child: InkWell(
        onTap: onTap,
        child: Column(children: [
          InfoRow(label: "From", value: orNotSet(profile.from)),
          const Divider(indent: 18, endIndent: 18),
          InfoRow(label: "Based", value: orNotSet(profile.based)),
        ]),
      ),
    );
  }
}

class BackgroundUpdatesRow extends StatefulWidget {
  const BackgroundUpdatesRow({super.key});

  @override
  State<BackgroundUpdatesRow> createState() => BackgroundUpdatesRowState();
}

class BackgroundUpdatesRowState extends State<BackgroundUpdatesRow>
    with WidgetsBindingObserver {
  late Future<LocationPermission> permission = Geolocator.checkPermission();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
    }
  }

  void refresh() {
    setState(() { permission = Geolocator.checkPermission(); });
  }

  Future<void> turnOn() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (BuildContext context) => const BackgroundLocationScreen()
    ));
    refresh();
  }

  Future<void> turnOff() async {
    final open = await confirmSheet(context,
      title: "Turn off background updates?",
      message: "In your phone's settings, set Boing's location access to "
        "\"Allow only while using the app\". Boing will then only update "
        "your location while it's open.",
      confirmLabel: "Open settings",
      danger: false,
    );
    if (open) {
      await Geolocator.openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: permission,
      builder: (context, snapshot) {
        final always = snapshot.data == LocationPermission.always;
        return SwitchRow(
          title: "Background updates",
          subtitle: "Update location when app is closed",
          value: always,
          onChanged: snapshot.hasData
            ? (value) => value ? turnOn() : turnOff()
            : null,
        );
      },
    );
  }
}

class QuietPlaces extends StatelessWidget {
  final List<Map<String, dynamic>> places;
  final ReportedPosition? position;
  final Future<void> Function(Map<String, Object> data) onSave;

  const QuietPlaces({super.key, required this.places, required this.position,
    required this.onSave});

  @override
  Widget build(BuildContext context) {
    final current = position;
    final full = places.length >= maxMutedPlaces;
    return Section(
      title: "Quiet places",
      subtitle: "You won't be notified about friends in these places",
      child: CardList(children: [
        for (final place in places)
          ActionRow(
            icon: Icons.notifications_off_outlined,
            title: place["label"] ?? "Quiet place",
            subtitle: placeDetails(place),
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded, size: 20,
                color: BoingColors.muted),
              tooltip: "Remove ${place["label"] ?? "quiet place"}",
              onPressed: () => onSave({
                "mutedPlaces": FieldValue.arrayRemove([place]),
              }),
            ),
          ),
        ActionRow(
          icon: Icons.add_rounded,
          title: "Add current location",
          subtitle: current == null
            ? "Waiting for your location"
            : full
              ? "You can have up to $maxMutedPlaces quiet places"
              : cityOf(current.label),
          onTap: current == null || full ? null : () => add(context, current),
        ),
      ]),
    );
  }

  Future<void> add(BuildContext context, ReportedPosition current) async {
    final place = await showSheet<Map<String, Object>>(context,
      (sheetContext) => QuietPlaceSheet(position: current));
    if (place != null) {
      await onSave({"mutedPlaces": FieldValue.arrayUnion([place])});
    }
  }
}

class QuietPlaceSheet extends StatefulWidget {
  final ReportedPosition position;

  const QuietPlaceSheet({super.key, required this.position});

  @override
  State<QuietPlaceSheet> createState() => QuietPlaceSheetState();
}

class QuietPlaceSheetState extends State<QuietPlaceSheet> {
  final TextEditingController label = TextEditingController();
  int radius = 10;

  @override
  void dispose() {
    label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SheetBody(
      title: "Make this a quiet place",
      message: "You won't be notified about friends while you're within "
        "$radius km of here. Friends will still be notified about you.",
      children: [
        LabeledField(
          label: "Name",
          controller: label,
          hint: "Home",
          maxLength: maxPlaceLength,
          textCapitalization: TextCapitalization.words,
        ),
        Text("Radius", style: Theme.of(context).textTheme.labelMedium),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final km in mutedRadiiKm)
            ChoiceChip(
              label: Text("$km km"),
              selected: radius == km,
              showCheckmark: false,
              onSelected: (_) => setState(() { radius = km; }),
            ),
        ]),
        const SizedBox(height: 4),
        FilledButton(
          onPressed: () => Navigator.pop(
            context, mutedPlace(widget.position, radius, label.text)),
          child: const Text("Add"),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}

Future<void> deleteAccount(BuildContext context, User user) async {
  final navigator = Navigator.of(context);
  final apple = usesApple(user);
  final confirmed = apple
    ? await confirmSheet(context,
        title: "Delete your account?",
        message: "This permanently removes your profile, friends and "
          "settings. You'll confirm with your Apple Account next.",
        confirmLabel: "Delete account")
    : await showSheet<bool>(context,
        (sheetContext) => DeleteAccountSheet(email: user.email ?? ""));
  if (confirmed != true) {
    return;
  }
  try {
    if (apple) {
      await revokeApple(user);
    }
    await functions.httpsCallable("deleteAccount").call();
  } on FirebaseAuthException catch (e) {
    if (e.code != "canceled") {
      showMessage(authError(e, "Couldn't delete your account. Try again."));
    }
    return;
  } on FirebaseFunctionsException catch (e) {
    showMessage(e.code == "failed-precondition"
      ? "Please log out and log back in to delete your account"
      : "Couldn't delete your account. Try again.");
    return;
  }
  await PushNotifications.instance.stop();
  await FirebaseAuth.instance.signOut();
  showMessage("Account deleted");
  navigator.popUntil((route) => route.isFirst);
}

Future<void> revokeApple(User user) async {
  final result = await user.reauthenticateWithProvider(appleProvider);
  final code = result.additionalUserInfo?.authorizationCode;
  if (code != null) {
    await FirebaseAuth.instance.revokeTokenWithAuthorizationCode(code);
  }
}

class DeleteAccountSheet extends StatefulWidget {
  final String email;

  const DeleteAccountSheet({super.key, required this.email});

  @override
  State<DeleteAccountSheet> createState() => DeleteAccountSheetState();
}

class DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final TextEditingController typed = TextEditingController();

  @override
  void dispose() {
    typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = typed.text.trim() == widget.email;
    return SheetBody(
      title: "Delete your account?",
      message: "This permanently removes your profile, friends and settings. "
        "Type your email to confirm.",
      children: [
        LabeledField(
          label: "Email",
          controller: typed,
          hint: widget.email,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 4),
        FilledButton(
          style: dangerFilled,
          onPressed: matches ? () => Navigator.pop(context, true) : null,
          child: const Text("Delete account"),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text("Cancel"),
        ),
      ],
    );
  }
}
