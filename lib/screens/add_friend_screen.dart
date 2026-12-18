import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../data/network.dart';
import '../data/profiles.dart';
import '../services/friend_links.dart';
import '../services/functions.dart';
import '../services/navigation.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import '../widgets/avatar.dart';
import '../widgets/buttons.dart';
import '../widgets/empty_state.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/sheets.dart';

Future<String> sendFriendRequest(String code) async {
  try {
    final result = await functions.httpsCallable("sendFriendRequest")
      .call({"qrid": code});
    return result.data as String;
  } catch (e) {
    return "failed";
  }
}

Future<({String result, String name})> lookupFriendCode(String code) async {
  try {
    final result = await functions.httpsCallable("lookupFriendCode")
      .call({"qrid": code});
    final data = result.data as Map;
    return (
      result: data["result"] as String,
      name: data["name"] as String? ?? "",
    );
  } catch (e) {
    return (result: "failed", name: "");
  }
}

Future<void> confirmFriendLink(BuildContext context, String code) async {
  final lookup = await lookupFriendCode(code);
  if (lookup.result != "found") {
    showMessage(requestMessage(lookup.result));
    return;
  }
  if (!context.mounted) {
    return;
  }
  final name = lookup.name.isEmpty ? "this person" : lookup.name;
  final confirmed = await confirmSheet(context,
    title: "Add $name?",
    message: "We'll send $name a friend request.",
    confirmLabel: "Send request",
    danger: false,
  );
  if (confirmed) {
    showMessage(requestMessage(await sendFriendRequest(code)));
  }
}

class AddFriendScreen extends StatefulWidget {
  const AddFriendScreen({super.key});

  @override
  State<AddFriendScreen> createState() => AddFriendScreenState();
}

class AddFriendScreenState extends State<AddFriendScreen> {
  final String uid = FirebaseAuth.instance.currentUser!.uid;
  late final Stream<String?> code = FirebaseFirestore.instance
    .collection("private").doc(uid).snapshots()
    .map((doc) => doc.data()?["qrid"] as String?);
  late final Stream<Profile> profile = profileStream(uid);
  bool scanning = false;

  Future<void> reset() async {
    final confirmed = await confirmSheet(context,
      title: "Get a new code?",
      message: "Your old code and link will stop working. Your friends "
        "stay as they are.",
      confirmLabel: "Get a new code",
      danger: false,
    );
    if (!confirmed) {
      return;
    }
    try {
      await functions.httpsCallable("resetQrId").call();
      showMessage("New code ready");
    } catch (e) {
      showMessage("Couldn't get a new code. Try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const CircleBackButton(),
                const SizedBox(width: 12),
                Expanded(child: Text("Add friends",
                  style: Theme.of(context).textTheme.headlineMedium)),
                MoreButton(items: [
                  MoreItem(
                    icon: Icons.refresh_rounded,
                    label: "Get a new code",
                    onSelected: reset,
                  ),
                ]),
              ]),
              const SizedBox(height: 18),
              SegmentedTabs(
                tabs: const [SegmentedTab("Code"), SegmentedTab("Scan")],
                selected: scanning ? 1 : 0,
                onChanged: (index) =>
                  setState(() { scanning = index == 1; }),
              ),
              const SizedBox(height: 18),
              Expanded(child: scanning
                ? const ScanTab()
                : SingleChildScrollView(
                    child: CodeTab(code: code, profile: profile))),
            ],
          ),
        ),
      ),
    );
  }
}

class CodeTab extends StatelessWidget {
  final Stream<String?> code;
  final Stream<Profile> profile;

  const CodeTab({super.key, required this.code, required this.profile});

  Future<void> copy(String code) async {
    await Clipboard.setData(ClipboardData(text: friendLink(code).toString()));
    showMessage("Link copied");
  }

  Future<void> share(String code) async {
    await SharePlus.instance.share(ShareParams(
      text: "Add me on Boing! ${friendLink(code)}",
    ));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: code,
      builder: (context, codeSnapshot) {
        if (codeSnapshot.connectionState == ConnectionState.waiting) {
          return const Loading();
        }
        final qrid = codeSnapshot.data;
        if (qrid == null || qrid.isEmpty) {
          return const EmptyState(
            title: "Your code is missing",
            message: "Get a new code from the menu above.",
          );
        }
        return StreamBuilder(
          stream: profile,
          builder: (context, profileSnapshot) => CodeCard(
            code: qrid,
            name: profileSnapshot.data?.name ?? "",
            onCopy: () => copy(qrid),
            onShare: () => share(qrid),
          ),
        );
      },
    );
  }
}

class CodeCard extends StatelessWidget {
  final String code;
  final String name;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  const CodeCard({super.key, required this.code, required this.name,
    required this.onCopy, required this.onShare});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: BoingColors.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: BoingColors.border),
        boxShadow: [BoxShadow(
          color: BoingColors.primary.withValues(alpha: 0.12),
          blurRadius: 36,
          offset: const Offset(0, 14),
        )],
      ),
      child: Column(children: [
        Avatar(name: name, size: 64),
        const SizedBox(height: 10),
        Text(name, textAlign: TextAlign.center,
          style: heading(26, FontWeight.w800, letterSpacing: -0.3)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: BoingColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: BoingColors.border),
          ),
          child: Semantics(
            label: "Your friend QR code",
            image: true,
            child: QrImageView(
              data: friendLink(code).toString(),
              size: 204,
              padding: EdgeInsets.zero,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square, color: BoingColors.ink),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: BoingColors.ink),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text("Copy link"),
          )),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(
            onPressed: onShare,
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: const Text("Share"),
          )),
        ]),
      ]),
    );
  }
}

class ScanTab extends StatefulWidget {
  const ScanTab({super.key});

  @override
  State<ScanTab> createState() => ScanTabState();
}

class ScanTabState extends State<ScanTab> {
  final MobileScannerController camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode]);
  bool sending = false;

  @override
  void dispose() {
    camera.dispose();
    super.dispose();
  }

  Future<void> send(String scanned) async {
    if (sending) {
      return;
    }
    final navigator = Navigator.of(context);
    setState(() { sending = true; });
    final code = codeFromScan(scanned);
    final result = code == null ? "notBoing" : await sendFriendRequest(code);
    showMessage(requestMessage(result));
    if (result == "added") {
      navigator.pop();
      return;
    }
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() { sending = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: BoingColors.ink),
        MobileScanner(
          controller: camera,
          onDetect: (capture) {
            final code = capture.barcodes.firstOrNull?.rawValue;
            if (code != null) {
              send(code);
            }
          },
        ),
        const Center(child: SizedBox.square(
          dimension: 200,
          child: CustomPaint(painter: CornersPainter()),
        )),
        Positioned(
          left: 0,
          right: 0,
          bottom: 22,
          child: Text("Scan a Boing QR code",
            textAlign: TextAlign.center,
            style: body(15, FontWeight.w500, color: BoingColors.glow)),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Row(children: [
            CameraButton(
              icon: Icons.flashlight_on_outlined,
              tooltip: "Torch",
              onPressed: camera.toggleTorch,
            ),
            const SizedBox(width: 8),
            CameraButton(
              icon: Icons.cameraswitch_outlined,
              tooltip: "Switch camera",
              onPressed: camera.switchCamera,
            ),
          ]),
        ),
      ]),
    );
  }
}

class CameraButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const CameraButton({super.key, required this.icon, required this.tooltip,
    required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      style: IconButton.styleFrom(
        backgroundColor: Colors.black38,
        foregroundColor: Colors.white,
      ),
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
    );
  }
}

class CornersPainter extends CustomPainter {
  const CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 34.0;
    const radius = 18.0;
    final paint = Paint()
      ..color = BoingColors.accent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final corner in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ]) {
      final dx = corner.dx == 0 ? 1.0 : -1.0;
      final dy = corner.dy == 0 ? 1.0 : -1.0;
      canvas.drawPath(Path()
        ..moveTo(corner.dx, corner.dy + dy * arm)
        ..lineTo(corner.dx, corner.dy + dy * radius)
        ..arcToPoint(Offset(corner.dx + dx * radius, corner.dy),
          radius: const Radius.circular(radius),
          clockwise: dx * dy > 0)
        ..lineTo(corner.dx + dx * arm, corner.dy), paint);
    }
  }

  @override
  bool shouldRepaint(CornersPainter oldDelegate) => false;
}
