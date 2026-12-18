import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import 'authentication_layout.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String email;

  const ForgotPasswordScreen({super.key, required this.email});

  @override
  State<ForgotPasswordScreen> createState() => ForgotPasswordScreenState();
}

class ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController email =
    TextEditingController(text: widget.email);
  bool busy = false;
  bool sent = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> send() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.text.trim());
      if (mounted) {
        setState(() {
          busy = false;
          sent = true;
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = authError(e, "Couldn't send the email. Try again.");
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (sent) {
      return AuthenticationLayout(
        title: "Check your email",
        subtitle: "If ${email.text.trim()} has a Boing account, we've sent "
          "a link to reset your password.",
        children: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Back to sign in"),
          ),
        ],
      );
    }
    return AuthenticationLayout(
      title: "Forgot password?",
      subtitle: "We'll email you a link to choose a new one.",
      children: [
        LabeledField(
          label: "Email",
          controller: email,
          hint: "you@example.com",
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.send,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => send(),
        ),
        if (error != null) ErrorText(error),
        FilledButton(
          onPressed: busy ? null : send,
          child: BusyLabel("Send reset link", busy: busy),
        ),
        Text("Signed up with Google? Use Continue with Google instead.",
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: BoingColors.muted)),
      ],
    );
  }
}
