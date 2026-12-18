import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/navigation.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import 'authentication_layout.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => ChangePasswordScreenState();
}

class ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final password = TextEditingController();
  final confirmation = TextEditingController();
  String? error;
  bool busy = false;

  @override
  void dispose() {
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthenticationLayout(
      title: "Change password",
      children: [
        PasswordField(
          label: "New password",
          controller: password,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
        ),
        PasswordField(
          label: "Confirm password",
          controller: confirmation,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => changePassword(),
        ),
        if (error != null) ErrorText(error),
        FilledButton(
          onPressed: busy ? null : changePassword,
          child: BusyLabel("Save password", busy: busy),
        ),
      ],
    );
  }

  Future<void> changePassword() async {
    if (password.text != confirmation.text) {
      setState(() { error = "Passwords don't match"; });
      return;
    }
    final navigator = Navigator.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseAuth.instance.currentUser!.updatePassword(password.text);
      showMessage("Password changed");
      navigator.pop();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = authError(e, "Couldn't change your password. Try again.");
        });
      }
    }
  }
}
