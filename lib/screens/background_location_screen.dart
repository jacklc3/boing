import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../services/background_location.dart';
import '../theme/colors.dart';
import '../widgets/buttons.dart';

class BackgroundLocationScreen extends StatelessWidget {
  const BackgroundLocationScreen({super.key});

  String get choice => Platform.isIOS ? "Always" : "Allow all the time";

  String get frequency => Platform.isIOS
    ? "whenever you move about 500 metres"
    : "about once an hour";

  Future<void> allow(BuildContext context) async {
    final navigator = Navigator.of(context);
    await requestBackgroundLocation();
    await syncBackgroundUpdates();
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: CircleBackButton(),
              ),
              const SizedBox(height: 12),
              const Icon(Icons.travel_explore, size: 64,
                color: BoingColors.primary),
              const SizedBox(height: 20),
              Text(
                "Find friends in the background",
                style: textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                "To notify you when a friend is nearby, Boing checks your "
                "approximate location in the background $frequency. "
                "Only your approximate location is stored on the server and "
                "cannot be seen by other users."
                "\n\n"
                "On the next screen, choose \"$choice\". You can pause sharing "
                "on the You tab at any time.",
                style: textTheme.bodyMedium?.copyWith(
                  color: BoingColors.inkSoft),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => allow(context),
                child: const Text("Continue"),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Only while Boing is open"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
