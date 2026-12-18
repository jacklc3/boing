import 'package:material_ui/material_ui.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/apple_auth.dart';
import '../theme/colors.dart';
import '../theme/theme.dart';
import '../widgets/apple_mark.dart';
import '../widgets/buttons.dart';
import '../widgets/fields.dart';
import '../widgets/google_mark.dart';
import '../widgets/logo.dart';
import 'authentication_layout.dart';
import 'forgot_password_screen.dart';
import 'create_account_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => SignInScreenState();
}

class SignInScreenState extends State<SignInScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool busy = false;
  String? validationMessage;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AuthenticationLayout(
      showBack: false,
      header: Column(children: [
        const SizedBox(height: 40),
        const BoingLogo(),
        const SizedBox(height: 10),
        Text("Boing", style: textTheme.displayLarge),
        const SizedBox(height: 10),
        Text("For spontaneously bumping into friends.",
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(fontSize: 17,
            color: BoingColors.muted)),
        const SizedBox(height: 24),
      ]),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text("New to Boing?", style: textTheme.bodyMedium?.copyWith(
            color: BoingColors.muted)),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (BuildContext context) => const CreateAccountScreen(),
            )),
            child: const Text("Create an account"),
          ),
        ],
      ),
      children: [
        if (offersApple)
          FilledButton.icon(
            style: appleFilled,
            onPressed: busy ? null : useAppleAuthentication,
            icon: const AppleMark(),
            label: const Text("Continue with Apple"),
          ),
        OutlinedButton.icon(
          onPressed: busy ? null : useGoogleAuthentication,
          icon: const GoogleMark(),
          label: const Text("Continue with Google"),
        ),
        const OrDivider(),
        AutofillGroup(child: Column(children: [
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
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => useEmailPasswordAuthentication(),
          ),
        ])),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            style: link.merge(TextButton.styleFrom(
              textStyle: body(14, FontWeight.w500))),
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (BuildContext context) =>
                ForgotPasswordScreen(email: emailController.text.trim()),
            )),
            child: const Text("Forgot password?"),
          ),
        ),
        if (validationMessage != null) ErrorText(validationMessage),
        FilledButton(
          onPressed: busy ? null : useEmailPasswordAuthentication,
          child: BusyLabel("Sign in", busy: busy),
        ),
      ],
    );
  }

  void finish({String? error}) {
    if (mounted) {
      setState(() {
        busy = false;
        validationMessage = error;
      });
    }
  }

  Future<void> useEmailPasswordAuthentication() async {
    setState(() {
      busy = true;
      validationMessage = null;
    });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text);
      finish();
    } on FirebaseAuthException catch (e) {
      finish(error: authError(e, "Couldn't sign in. Try again."));
    }
  }

  Future<void> useAppleAuthentication() async {
    setState(() {
      busy = true;
      validationMessage = null;
    });
    try {
      await FirebaseAuth.instance.signInWithProvider(appleProvider);
      finish();
    } on FirebaseAuthException catch (e) {
      finish(error: e.code == "canceled"
        ? null : authError(e, "Couldn't sign in with Apple. Try again."));
    }
  }

  Future<void> useGoogleAuthentication() async {
    setState(() {
      busy = true;
      validationMessage = null;
    });
    try {
      final googleUser = await GoogleSignIn.instance.authenticate();
      final credential = GoogleAuthProvider.credential(
        idToken: googleUser.authentication.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      finish();
    } on GoogleSignInException catch (e) {
      finish(error: e.code == GoogleSignInExceptionCode.canceled
        ? null : "Couldn't sign in with Google. Try again.");
    } on FirebaseAuthException catch (e) {
      finish(error: authError(e, "Couldn't sign in with Google. Try again."));
    }
  }
}
