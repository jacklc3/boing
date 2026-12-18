import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../data/profiles.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import 'authentication_layout.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => CreateAccountScreenState();
}

class CreateAccountScreenState extends State<CreateAccountScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool busy = false;
  String? validationMessage;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> createUser() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      setState(() { validationMessage = "Enter your name"; });
      return;
    }
    final navigator = Navigator.of(context);
    setState(() {
      busy = true;
      validationMessage = null;
    });
    try {
      final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text);
      await profiles.doc(credential.user!.uid).set({"name": name},
        SetOptions(merge: true));
      navigator.popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          validationMessage = authError(e, "Couldn't create your account. Try again.");
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthenticationLayout(
      title: "Create an account",
      children: [
        AutofillGroup(child: Column(children: [
          LabeledField(
            label: "Name",
            controller: nameController,
            maxLength: maxNameLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
          const SizedBox(height: 14),
          LabeledField(
            label: "Email",
            controller: emailController,
            hint: "you@example.com",
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
          ),
          const SizedBox(height: 14),
          PasswordField(
            label: "Password",
            controller: passwordController,
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => createUser(),
          ),
        ])),
        if (validationMessage != null) ErrorText(validationMessage),
        FilledButton(
          onPressed: busy ? null : createUser,
          child: BusyLabel("Create account", busy: busy),
        ),
      ],
    );
  }
}
